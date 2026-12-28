from __future__ import annotations

import re
from pathlib import Path

from lib import COMP, SHELL


def _code_without_comment_lines(src: str, prefix: str) -> str:
    return "\n".join(
        line for line in src.splitlines() if not line.lstrip().startswith(prefix)
    )


def _function_body(src: str, name: str) -> str | None:
    m = re.search(rf"\bfunction\s+{re.escape(name)}\s*\([^)]*\)\s*(?::\s*\S+\s*)?\{{", src)
    if not m:
        return None
    i = m.end()
    start = i
    depth = 1
    while i < len(src):
        ch = src[i]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return src[start:i]
        i += 1
    return None


def register(s) -> None:
    # Sidebar wheel scroll: WheelScroll overlay must drive the Flickable.
    sidebar = (SHELL / "modules" / "sidebar" / "Sidebar.qml").read_text(encoding="utf-8")
    s.ok("sidebar has Flickable flick", re.search(r"Flickable\s*\{\s*id:\s*flick\b", sidebar) is not None)
    s.ok("sidebar has WheelScroll", "WheelScroll" in sidebar)
    ws = re.search(r"WheelScroll\s*\{([^}]*)\}", sidebar, re.S)
    s.ok("sidebar WheelScroll block", ws is not None)
    if ws:
        block = ws.group(1)
        s.ok("sidebar WheelScroll wired to flick", re.search(r"\bflick:\s*flick\b", block) is not None, block.strip())
        s.ok("sidebar WheelScroll fills flick", re.search(r"anchors\.fill:\s*flick\b", block) is not None, block.strip())

    # Idle is owned by the shell; compositor autostart must not launch an idle daemon.
    hypr_auto = (COMP / "hyprland" / "modules" / "autostart.lua").read_text(encoding="utf-8")
    auto_code = _code_without_comment_lines(hypr_auto, "--")
    s.ok("autostart.lua does not launch hypridle", "hypridle" not in auto_code, auto_code[-300:])
    s.ok("autostart.lua does not launch swayidle", "swayidle" not in auto_code, auto_code[-300:])
    niri_auto = (COMP / "niri" / "config" / "autostart.kdl").read_text(encoding="utf-8")
    niri_code = _code_without_comment_lines(niri_auto, "//")
    s.ok("niri autostart does not launch idle daemon", "hypridle" not in niri_code and "swayidle" not in niri_code, niri_code)

    # Reload scripts must stop both the plain `quickshell` and the Nix-wrapped
    # `.quickshell-wra` process names and refuse to start a duplicate if the old
    # one survives. Static checks only: never run these against a live session.
    for label, path in (
        ("hyprland", COMP / "hyprland" / "scripts" / "reload-shell.sh"),
        ("niri", COMP / "niri" / "scripts" / "reload-shell.sh"),
    ):
        src = path.read_text(encoding="utf-8")
        code = _code_without_comment_lines(src, "#")
        s.ok(f"reload {label} syntax", Path(path).is_file())
        s.ok(
            f"reload {label} matches plain and wrapped quickshell",
            any(
                "quickshell" in line and "quickshell-wra" in line and "pgrep" not in line
                for line in code.splitlines()
            ),
            "process matcher does not cover quickshell and .quickshell-wra together",
        )
        s.ok(
            f"reload {label} kills matched pids",
            re.search(r"\bkill\b[^\n]*\$\{?pids", code) is not None,
            "kill does not target collected quickshell pids",
        )
        s.ok(
            f"reload {label} avoids bare killall",
            "killall -q quickshell" not in code and "killall quickshell" not in code,
            "killall -q quickshell misses wrapped process",
        )
        s.ok(
            f"reload {label} refuses duplicate launch",
            "refusing to launch a duplicate" in code
            or re.search(r"if\s+!\s+stop_shell\b", code) is not None,
            "no guard when old quickshell survives",
        )

    # Ticks were dropped from the chrome; Face must not reference missing tokens.
    face = (SHELL / "modules" / "widgets" / "Face.qml").read_text(encoding="utf-8")
    s.ok("Face.qml no Theme.tick references", "Theme.tick" not in face, "Theme.tick still referenced")

    # Logout must not unlock before session teardown.
    comp = (SHELL / "services" / "Compositor.qml").read_text(encoding="utf-8")
    body = _function_body(comp, "exitSession")
    s.ok("Compositor.exitSession found", body is not None)
    if body is not None:
        s.ok("Compositor.exitSession does not unlock", "Lock.unlock" not in body, body.strip()[:240])

    # Clipboard content must not be interpolated into a shell command argv.
    for rel in ("modules/clipboard/Clipboard.qml", "modules/launcher/Launcher.qml"):
        src = (SHELL / rel).read_text(encoding="utf-8")
        s.ok(
            f"{rel} clipboard content not in printf argv",
            "printf '%s\\\\n' ${shellQuote" not in src,
            "printf + shellQuote still present",
        )
        bad = re.search(r"execDetached\s*\(\s*\[\s*\"bash\"\s*,\s*\"-c\"\s*,\s*`[^`]*shellQuote", src, re.S)
        s.ok(
            f"{rel} clipboard process does not interpolate shellQuote",
            bad is None,
            bad.group(0)[:160] if bad else "",
        )

    # Qt's QML JS engine lacks Intl and ignores Date.toLocaleTimeString options,
    # which silently turned the 24-hour default into the system locale's 12-hour
    # format. Time must format explicitly and read non-local zones with TZ.
    time_src = (SHELL / "services" / "Time.qml").read_text(encoding="utf-8")
    time_code = _code_without_comment_lines(time_src, "//")
    s.ok("Time.qml no toLocaleTimeString", "toLocaleTimeString" not in time_code)
    s.ok("Time.qml explicit formatTime", "Qt.formatTime" in time_code and "formatClock" in time_code)
    s.ok("Time.qml zone TZ probe", 'TZ="$z" date' in time_code)
    config_src = (SHELL / "services" / "Config.qml").read_text(encoding="utf-8")
    config_code = _code_without_comment_lines(config_src, "//")
    s.ok("Config.qml no Intl dependency", "Intl.DateTimeFormat" not in config_code)
