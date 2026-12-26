"""Windows Discord IPC for VCPRESENCE. No external dependencies."""
import argparse
import json
import os
import struct
import time
import uuid
from pathlib import Path

from vcpresence_state import sample

APP = "1584830952230625523"


def send(pipe, opcode, payload):
    frame = struct.pack("<II", opcode, len(payload)) + payload
    if pipe.write(frame) != len(frame):
        raise OSError("Incomplete frame")


def receive(pipe, count, deadline):
    import ctypes
    import msvcrt
    handle = ctypes.c_void_p(msvcrt.get_osfhandle(pipe.fileno()))
    available = ctypes.c_ulong()
    data = bytearray()
    while len(data) < count:
        if time.monotonic() >= deadline:
            raise TimeoutError()
        if not ctypes.windll.kernel32.PeekNamedPipe(handle, None, 0, None, ctypes.byref(available), None):
            raise OSError("Disconnected")
        if not available.value:
            time.sleep(0.02)
            continue
        chunk = pipe.read(min(count - len(data), available.value))
        if not chunk:
            raise OSError("Disconnected")
        data.extend(chunk)
    return bytes(data)


def exchange(pipe, message, read=receive):
    nonce = message.get("nonce")
    send(pipe, int(nonce is not None), json.dumps(message).encode())
    deadline = time.monotonic() + 3
    while True:
        opcode, size = struct.unpack("<II", read(pipe, 8, deadline))
        if size > 1048576 or opcode not in (1, 3, 4):
            raise OSError("Invalid response")
        payload = read(pipe, size, deadline)
        if opcode == 3:
            send(pipe, 4, payload)
            continue
        if opcode == 4:
            continue
        reply = json.loads(payload)
        if not isinstance(reply, dict) or reply.get("evt") == "ERROR":
            raise OSError("RPC rejected")
        if (nonce and reply.get("nonce") == nonce) or (not nonce and reply.get("evt") == "READY"):
            return


def connect():
    for index in range(10):
        try:
            pipe = open(r"\\.\pipe\discord-ipc-" + str(index), "r+b", buffering=0)
        except OSError:
            continue
        try:
            exchange(pipe, {"v": 1, "client_id": APP})
            return pipe
        except BaseException:
            pipe.close()
            raise
    raise OSError("Discord unavailable")


def command(lines, start):
    activity = None
    if lines:
        activity = {"details": lines[0], "state": lines[1],
                    "assets": {"large_image": "logo_gta6_discord_1024"}}
        if lines[2]:
            activity["timestamps"] = {"start": start}
    return {"cmd": "SET_ACTIVITY", "args": {"pid": os.getpid(), "activity": activity},
            "nonce": str(uuid.uuid4())}


class Publisher:
    def __init__(self):
        self.pipe = self.last = self.start = None
        self.next_send = 0

    def close(self):
        if self.pipe:
            self.pipe.close()
        self.pipe = self.last = None

    def update(self, lines, now):
        if now < self.next_send or (not lines and not self.pipe):
            return
        if lines == self.last and now < self.next_send + 15:
            return
        self.next_send = now + 5
        try:
            if not self.pipe:
                self.pipe = connect()
            if self.start is None:
                self.start = int(time.time())
            exchange(self.pipe, command(lines, self.start))
            self.last = lines
            if not lines:
                self.start = None
                self.close()
        except (OSError, ValueError, RecursionError):
            self.close()
            print("Discord unavailable or rejected the update. Retrying in 5 seconds.")


def main():
    parser = argparse.ArgumentParser(description="VCPRESENCE")
    parser.add_argument("snapshot", type=Path)
    parser.add_argument("--preview", action="store_true", help="Watch locally without contacting Discord")
    args = parser.parse_args()
    publisher = Publisher()
    previous = object()
    try:
        while True:
            lines = sample(args.snapshot)
            if args.preview:
                if lines != previous:
                    print(" | ".join(lines[:2]) if lines else "Waiting for a fresh game snapshot", flush=True)
                    previous = lines
            else:
                publisher.update(lines, time.monotonic())
            time.sleep(1)
    except KeyboardInterrupt:
        pass
    finally:
        publisher.close()


if __name__ == "__main__":
    main()
