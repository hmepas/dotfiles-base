#!/usr/bin/python3
"""Keep a separate keyboard layout per running Steam game on Hyprland."""

import json
import os
import re
import select
import socket
import subprocess
import time
from pathlib import Path


LOG = Path.home() / ".local/share/Steam/logs/gameprocess_log.txt"
IPC = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"]


def hypr(command):
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(2)
        sock.connect(str(IPC / ".socket.sock"))
        sock.sendall(command.encode())
        with sock.makefile("rb") as response:
            return response.read()


class Layouts:
    def __init__(self):
        self.games = {}  # Steam's tracked PID -> AppID (native, Proton and gamescope)
        self.saved = {}  # AppID -> layout index; None is the ordinary desktop
        self.active = None
        self.pending_until = 0
        self.focus_pid = None

    def switch(self, app):
        if app == self.active:
            return
        keyboards = json.loads(hypr("j/devices"))["keyboards"]
        current = next((k["active_layout_index"] for k in keyboards if k["main"]), None)
        if current is None:
            return
        # Sample on departure, so Super+Space and Waybar both override the default.
        self.saved[self.active] = current
        target = self.saved.get(app, 0)  # kb_layout = us,ru
        if current != target:
            reply = hypr(f"/switchxkblayout all {target}")
            if reply.strip() != b"ok":
                raise RuntimeError(f"layout switch failed: {reply!r}")
        self.active = app

    def focus(self, launching=None):
        if not self.games and self.active is None:
            return
        window = json.loads(hypr("j/activewindow"))
        self.focus_pid = window.get("pid")
        app = self.games.get(self.focus_pid)
        if not window or window.get("class", "").lower() == "steam":
            # Celeste/FNA reads XKB before mapping its first window. Prime it while
            # Steam is launching, but never change the layout under another app.
            if launching:
                self.pending_until = time.monotonic() + 10
                self.switch(launching)
                return
            if time.monotonic() < self.pending_until:
                return
        self.pending_until = 0
        self.switch(app)

    def steam(self, line, *, replay=False):
        # Only parse Steam's process events; never execute or log launch arguments.
        event = line.partition(b"] ")[2]
        if m := re.match(rb"AppID (\d+) adding PID (\d+) as a tracked process", event):
            app, pid = map(int, m.groups())
            first = app not in self.games.values()
            self.games[pid] = app
            if not replay and (first or pid == self.focus_pid):
                self.focus(app if first else None)
        elif m := re.match(rb"AppID \d+ no longer tracking PID (\d+)", event):
            self.games.pop(int(m[1]), None)
        elif m := re.match(rb"Remove (\d+) from running list", event):
            app = int(m[1])
            self.games = {p: a for p, a in self.games.items() if a != app}
            if self.active == app:
                self.pending_until = 0
                self.switch(None)
            self.saved.pop(app, None)
        elif event.startswith(b"Client version:"):
            self.games.clear()
            self.pending_until = 0
            self.switch(None)
            self.saved.clear()


def run():
    state = Layouts()
    with socket.socket(socket.AF_UNIX) as events:
        events.connect(str(IPC / ".socket2.sock"))
        # Resume games already running at login/service restart, without replaying launches.
        history = LOG.read_bytes() if LOG.exists() else b""
        for line in history.rpartition(b"] Client version:")[2].splitlines():
            state.steam(line, replay=True)
        state.focus()
        # GNU tail uses inotify and follows the filename across Steam log rotation.
        cmd = ["/usr/bin/tail", "-F", "-c", f"+{len(history) + 1}", str(LOG)]
        with subprocess.Popen(cmd, stdout=subprocess.PIPE) as tail:
            buffers = {events: b"", tail.stdout: b""}
            try:
                while True:
                    timeout = max(0, state.pending_until - time.monotonic()) if state.pending_until else None
                    ready, _, _ = select.select(list(buffers), [], [], timeout)
                    if not ready:
                        state.focus()
                    for source in ready:
                        data = os.read(source.fileno(), 65536)
                        if not data:
                            raise ConnectionError("Hyprland or Steam event stream closed")
                        *lines, buffers[source] = (buffers[source] + data).split(b"\n")
                        for line in lines:
                            if source is tail.stdout:
                                state.steam(line)
                            elif line.startswith(b"activewindowv2>>"):
                                state.focus()
            finally:
                tail.terminate()


if __name__ == "__main__":
    run()
