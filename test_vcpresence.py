"""VCPRESENCE offline checks. No game or Discord needed."""
import io
import json
import struct
import unittest
from unittest.mock import Mock, patch

import vcpresence as rpc
import vcpresence_state as state


class TestVCPRESENCE(unittest.TestCase):
    def setUp(self):
        self.live = dict(active=True, online=True, protagonist="Jason", activity="Driving",
                         region="West", landmark="Park", money=84579, last_mission="Private")

    def test_mission(self):
        for person in ("Jason", "Lucia"):
            for title in ("Example", ""):
                live = dict(self.live, protagonist=person, in_mission=True, active_mission=title)
                expected = "Mission: Example" if title else "On a mission"
                self.assertEqual(state.render(dict(live=live)), ("Playing as " + person, expected + " - West"))
        self.assertEqual(state.render(dict(live=self.live)), ("Playing as Jason", "Driving - West"))

    def test_visibility(self):
        cfg = dict(show_character=False, show_precise_location=False, show_elapsed=False)
        data = dict(entries=dict(live=self.live, cfg=cfg))
        handle = Mock()
        handle.read.return_value = json.dumps(data).encode()
        with patch("builtins.open") as opened, patch.object(state.os, "fstat", return_value=Mock(st_mtime=10)):
            opened.return_value.__enter__.return_value = handle
            self.assertIsNone(state.sample("fixture", 41))
            lines = state.sample("fixture", 11)
            self.assertEqual(lines, ("Story Mode", "Driving - West", False))
            payload = rpc.command(lines, 10)["args"]["activity"]
            self.assertEqual(set(payload), {"details", "state", "assets"})
            handle.read.return_value = b"{"
            self.assertIsNone(state.sample("fixture", 11))

    def test_transitions(self):
        for key, expected in (("paused", "Paused"), ("loading", "Loading"), ("wasted", "Wasted"),
                              ("busted", "Busted"), ("switching_char", "Loading")):
            live = dict(self.live, **{key: True})
            self.assertEqual(state.render(dict(live=live))[1], expected)
            self.assertIsNone(state.render(dict(live=live, cfg=dict(show_menu_state=False))))
        for flags in (dict(active=False), dict(demo=True), dict(online=False)):
            self.assertIsNone(state.render(dict(live=dict(self.live, **flags))))

    @patch.object(state, "venues", return_value=[("Test Mod Shop", (0, 0, 0))])
    def test_proximity(self, _):
        live = dict(self.live, x=0, y=1, z=0, speed_mph=0)
        cfg = dict(show_precise_location=True)
        self.assertEqual(state.render(dict(live=live, cfg=cfg))[1], "In a vehicle - Near Test Mod Shop")
        for change in (dict(z=10), dict(x=30), dict(speed_mph=10)):
            self.assertFalse(state.nearby(dict(live, **change)))

    def test_handshake(self):
        pipe = io.BytesIO()
        ready = b'{"evt":"READY"}'
        responses = io.BytesIO(struct.pack("<II", 3, 1) + b"x" + struct.pack("<II", 1, len(ready)) + ready)
        rpc.exchange(pipe, {"v": 1}, lambda _, size, deadline: responses.read(size))
        self.assertTrue(pipe.getvalue().endswith(struct.pack("<II", 4, 1) + b"x"))

    @patch.object(rpc, "connect")
    @patch.object(rpc, "exchange")
    def test_publisher(self, send, connect):
        pub = rpc.Publisher()
        pub.update(("Playing as Jason", "Driving", True), 0)
        pub.update(("Playing as Lucia", "Swimming", True), 1)
        pub.update(("Playing as Lucia", "Swimming", True), 5)
        pub.update(("Playing as Lucia", "Swimming", True), 11)
        pub.update(None, 12)
        self.assertEqual(send.call_count, 3)
        activities = [call.args[1]["args"]["activity"] for call in send.call_args_list]
        self.assertEqual(activities[0]["timestamps"], activities[1]["timestamps"])
        self.assertIsNone(activities[2])
        connect.return_value.close.assert_called_once()
