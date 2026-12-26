"""VCPRESENCE: reduce game snapshots to two Discord lines."""
import hashlib
import json
import math
from functools import lru_cache
from pathlib import Path
import os
import re
import time

ACTIVITIES = frozenset((
    "Driving", "Riding as Passenger", "Riding", "Cycling", "Boating", "Flying",
    "On Foot", "Diving", "Swimming", "Skydiving", "Parachuting",
))
GAMES = frozenset((
    "Drone Racing", "Playing Basketball", "Playing Pool", "Working Out",
    "Playing Tennis", "Playing Golf", "Playing Bowling", "Playing Darts",
))


def label(value):
    if not isinstance(value, str) or len(value.encode("utf8", "replace")) > 58:
        return ""
    if not re.fullmatch(r"[^\W\d_][\w '&:(),!?.-]*", value) or any(c.isdigit() for c in value):
        return ""
    if re.search(r"unknown|wallet|bank|stash|money|https?|discord|loading|^none$", value, re.I):
        return ""
    return value.strip()


@lru_cache(maxsize=1)
def venues():
    path = Path(__file__).with_name("places.json")
    try:
        with path.open("rb") as stream:
            raw = stream.read(1048576)
    except OSError:
        return ()
    if hashlib.sha256(raw).hexdigest() != "a6a51bb868955b1396715c78db2cfdd16b9f0d3a48d21a710cd6b1e1aed8c2af":
        return ()
    return tuple((name, (x, y, z)) for name, _, x, y, z in json.loads(raw)
                 if name.endswith(("Shooting Range", "Mod Shop", "Customs", "Auto Shop")))


def nearby(live):
    point = tuple(live.get(axis) for axis in "xyz")
    speed = live.get("speed_mph")
    if not all(type(v) in (float, int) and -100000 < v < 100000 for v in point):
        return ""
    if type(speed) not in (float, int) or not 0 <= speed <= 2:
        return ""
    for name, center in venues():
        if abs(point[2] - center[2]) <= 4 and math.dist(point, center) <= 18:
            return "Near " + name
    return ""


def render(store):
    live = store.get("live")
    cfg = store.get("cfg", {})
    if not isinstance(live, dict) or not isinstance(cfg, dict):
        return None
    if live.get("active") is not True or live.get("demo") or not cfg.get("enabled", True):
        return None
    if not cfg.get("show_menu_state", True) and any(live.get(k) for k in (
            "loading", "initial_loading", "switching_char", "paused", "wasted", "busted")):
        return None
    if any(live.get(k) for k in ("loading", "initial_loading", "switching_char")):
        return "Story Mode", "Loading"
    if live.get("online") is not True:
        return None
    who = live.get("protagonist")
    details = "Playing as " + who if cfg.get("show_character", True) and who in ("Jason", "Lucia") else "Story Mode"
    for key, text in (("wasted", "Wasted"), ("busted", "Busted"), ("paused", "Paused")):
        if live.get(key):
            return details, text

    place = ""
    if cfg.get("show_location", True):
        if cfg.get("show_precise_location", False):
            place = nearby(live) or label(live.get("landmark"))
        place = place or label(live.get("region"))
    action = ""
    if live.get("in_mission") is True and cfg.get("show_mission", True):
        title = label(live.get("active_mission"))
        action = "Mission: " + title if title else "On a mission"
    elif cfg.get("show_activity", True):
        game = live.get("minigame")
        movement = live.get("activity")
        if live.get("in_cutscene"):
            action = "In a cutscene"
        elif isinstance(game, str) and game in GAMES:
            action = game
        elif live.get("in_race"):
            action = "Racing"
        elif live.get("on_call"):
            action = "On a call"
        elif live.get("in_shootout"):
            action = "In a shootout"
        elif isinstance(movement, str) and movement in ACTIVITIES:
            action = movement
            if movement == "Driving" and live.get("speed_mph") == 0:
                action = "In a vehicle"
    return details, " - ".join(filter(None, (action, place))) or "In game"


def sample(path, now=None):
    try:
        with open(path, "rb") as stream:
            age = (time.time() if now is None else now) - os.fstat(stream.fileno()).st_mtime
            if not 0 <= age <= 30:
                return None
            raw = stream.read(262145)
        if len(raw) > 262144:
            return None
        data = json.loads(raw.decode("utf-8-sig"))
        if not isinstance(data, dict):
            return None
        for key in ("values", "entries", "data"):
            if isinstance(data.get(key), dict) and "live" in data[key]:
                data = data[key]
                break
        lines = render(data)
        return (*lines, bool(data.get("cfg", {}).get("show_elapsed", True))) if lines else None
    except (OSError, ValueError, RecursionError):
        return None
