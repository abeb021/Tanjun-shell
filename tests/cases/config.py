from __future__ import annotations

import json
import py_compile
import re
import shutil
import subprocess
from pathlib import Path

from lib import COMP, PALETTE_KEYS, ROOT, SCRIPTS, SHELL, run

HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
COLOR_KEYS = tuple(k for k in PALETTE_KEYS if k not in ("name", "label", "kind"))
MAC = re.compile(r"^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$")
CLOCK = re.compile(r"^([0-9]{1,2}):([0-9]{2})$")
LUA_KEYS = {
    "fg": "text",
    "fgSub": "subtext0",
    "bg": "base",
    "surface": "surface0",
    "surfaceHover": "surface1",
    "accent": "border_primary",
}


def _luac(path: Path) -> subprocess.CompletedProcess:
    return run(["luac", "-p", str(path)])


def _lua_slots(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8")
    out = {}
    for key, val in re.findall(r'^\s*(\w+)\s*=\s*"rgb\(([0-9a-fA-F]{6})\)"', text, re.M):
        out[key] = f"#{val.lower()}"
    return out


def _theme_presets() -> list[dict[str, str]]:
    src = (SHELL / "services" / "Theme.qml").read_text(encoding="utf-8")
    m = re.search(r"readonly property var presets:\s*\[(.*?)\n\s*\]", src, re.S)
    if not m:
        return []
    rows = []
    for block in re.findall(r"\{([^{}]*)\}", m.group(1)):
        fields = dict(re.findall(r"(\w+):\s*\"([^\"]*)\"", block))
        if fields:
            rows.append(fields)
    return rows


def _is_int(v) -> bool:
    return isinstance(v, int) and not isinstance(v, bool)


class _Probe:
    """Collect validation failures without touching the real suite counters."""

    def __init__(self) -> None:
        self.failed: list[str] = []

    def ok(self, name: str, cond: bool, msg: str = "") -> None:
        if not cond:
            self.failed.append(f"{name}" + (f" ({msg})" if msg else ""))


def _clock_ok(val) -> bool:
    m = CLOCK.match(str(val or ""))
    if not m:
        return False
    h, mi = int(m.group(1)), int(m.group(2))
    return 0 <= h <= 23 and 0 <= mi <= 59


def _validate_config(s, prefix: str, cfg) -> None:
    s.ok(f"{prefix} object", isinstance(cfg, dict), f"not an object: {type(cfg).__name__}")
    if not isinstance(cfg, dict):
        return
    allowed_top = {"clock", "services", "appearance", "screens", "idle", "theme", "notifications"}
    for key in cfg:
        s.ok(f"{prefix}.{key} known", key in allowed_top, f"unknown top-level key {key}")

    clock = cfg.get("clock")
    if clock is not None:
        s.ok(f"{prefix}.clock object", isinstance(clock, dict), str(type(clock)))
        if isinstance(clock, dict):
            for key in clock:
                s.ok(f"{prefix}.clock.{key} known", key in {"zones", "twelveHour"}, str(key))
            if "twelveHour" in clock:
                s.ok(f"{prefix}.clock.twelveHour bool", isinstance(clock["twelveHour"], bool), str(clock["twelveHour"]))
            if "zones" in clock:
                zones = clock["zones"]
                s.ok(f"{prefix}.clock.zones list", isinstance(zones, list), str(type(zones)))
                for i, z in enumerate(zones or []):
                    ok = isinstance(z, dict) and isinstance(z.get("id"), str) and bool(z.get("id"))
                    if isinstance(z, dict) and "label" in z:
                        ok = ok and isinstance(z.get("label"), str)
                    s.ok(f"{prefix}.zone[{i}] valid", ok, str(z))

    services = cfg.get("services")
    if services is not None:
        s.ok(f"{prefix}.services object", isinstance(services, dict), str(type(services)))
        if isinstance(services, dict):
            for key in services:
                s.ok(
                    f"{prefix}.services.{key} known",
                    key in {"weatherCity", "backlight", "keyboard", "budsMac", "budsName"},
                    str(key),
                )
            for key, val in services.items():
                s.ok(f"{prefix}.services.{key} string", isinstance(val, str), str(val))
            mac = services.get("budsMac")
            if isinstance(mac, str) and mac:
                s.ok(f"{prefix}.services.budsMac format", bool(MAC.match(mac)), mac)

    appearance = cfg.get("appearance")
    if appearance is not None:
        s.ok(f"{prefix}.appearance object", isinstance(appearance, dict), str(type(appearance)))
        if isinstance(appearance, dict):
            allowed_ap = {
                "fontUi", "fontJp", "fontIcons", "fontPx", "style", "motion",
                "motionSpeed", "barEdge", "hoverMenus", "glass",
            }
            for key in appearance:
                s.ok(f"{prefix}.appearance.{key} known", key in allowed_ap, str(key))
            for key in ("fontUi", "fontJp", "fontIcons"):
                if key in appearance:
                    val = appearance[key]
                    s.ok(f"{prefix}.appearance.{key} string", isinstance(val, str), str(val))
            if "fontPx" in appearance:
                val = appearance["fontPx"]
                s.ok(
                    f"{prefix}.appearance.fontPx range",
                    _is_int(val) and (val == 0 or 6 <= val <= 64),
                    str(val),
                )
            if "style" in appearance:
                s.ok(
                    f"{prefix}.appearance.style valid",
                    appearance["style"] in ("minimal", "chrome", "tanjun", "panel", "silk", "smooth", "glass", ""),
                    str(appearance["style"]),
                )
            if "motion" in appearance:
                s.ok(
                    f"{prefix}.appearance.motion valid",
                    appearance["motion"] in ("quiet", "instant", "snappy", "soft", "off", "none", "fast", "slow", "default", ""),
                    str(appearance["motion"]),
                )
            if "motionSpeed" in appearance:
                val = appearance["motionSpeed"]
                s.ok(f"{prefix}.appearance.motionSpeed range", _is_int(val) and 50 <= val <= 200, str(val))
            if "barEdge" in appearance:
                s.ok(
                    f"{prefix}.appearance.barEdge valid",
                    appearance["barEdge"] in ("top", "bottom", "left", "right", ""),
                    str(appearance["barEdge"]),
                )
            for key in ("hoverMenus", "glass"):
                if key in appearance:
                    s.ok(f"{prefix}.appearance.{key} bool", isinstance(appearance[key], bool), str(appearance[key]))

    theme = cfg.get("theme")
    if theme is not None:
        s.ok(f"{prefix}.theme object", isinstance(theme, dict), str(type(theme)))
        if isinstance(theme, dict):
            for key in theme:
                s.ok(f"{prefix}.theme.{key} known", key in {"sampleWall"}, str(key))
            if "sampleWall" in theme:
                s.ok(f"{prefix}.theme.sampleWall bool", isinstance(theme["sampleWall"], bool), str(theme["sampleWall"]))

    notifications = cfg.get("notifications")
    if notifications is not None:
        s.ok(f"{prefix}.notifications object", isinstance(notifications, dict), str(type(notifications)))
        if isinstance(notifications, dict):
            for key in notifications:
                s.ok(f"{prefix}.notifications.{key} known", key in {"dnd"}, str(key))
            if "dnd" in notifications:
                s.ok(f"{prefix}.notifications.dnd bool", isinstance(notifications["dnd"], bool), str(notifications["dnd"]))

    screens = cfg.get("screens")
    if screens is not None:
        s.ok(f"{prefix}.screens object", isinstance(screens, dict), str(type(screens)))
        if isinstance(screens, dict):
            allowed_sc = {"gamma", "nightAt", "dayAt", "nightTemp", "nightOn"}
            for key in screens:
                s.ok(f"{prefix}.screens.{key} known", key in allowed_sc, str(key))
            if "gamma" in screens:
                val = screens["gamma"]
                s.ok(f"{prefix}.screens.gamma int", _is_int(val) and val >= 0, str(val))
            for key in ("nightAt", "dayAt"):
                if key in screens:
                    s.ok(f"{prefix}.screens.{key} clock", _clock_ok(screens[key]), str(screens[key]))
            if "nightTemp" in screens:
                val = screens["nightTemp"]
                s.ok(f"{prefix}.screens.nightTemp int", _is_int(val) and (val == 0 or 1000 <= val <= 20000), str(val))
            if "nightOn" in screens:
                s.ok(f"{prefix}.screens.nightOn bool", isinstance(screens["nightOn"], bool), str(screens["nightOn"]))

    idle = cfg.get("idle")
    if idle is not None:
        s.ok(f"{prefix}.idle object", isinstance(idle, dict), str(type(idle)))
        if isinstance(idle, dict):
            allowed_idle = {"dimMin", "lockMin", "dpmsMin", "sleepMin", "hibernateMin"}
            for key in idle:
                s.ok(f"{prefix}.idle.{key} known", key in allowed_idle, str(key))
            for key in ("dimMin", "lockMin", "dpmsMin", "sleepMin", "hibernateMin"):
                if key in idle:
                    val = idle[key]
                    # 0 disables a step in Settings; negative values are invalid.
                    s.ok(f"{prefix}.idle.{key} >= 0", _is_int(val) and val >= 0, str(val))


def _palette_checks(s, palettes: list[Path]) -> dict[str, dict]:
    by_name: dict[str, dict] = {}
    for p in palettes:
        try:
            data = json.loads(p.read_text(encoding="utf-8"))
            err = ""
        except json.JSONDecodeError as e:
            data = {}
            err = str(e)
        s.ok(f"palette json {p.stem}", not err, err)
        if not isinstance(data, dict):
            data = {}
            s.ok(f"palette {p.stem} object", False, type(data).__name__)
        for key in PALETTE_KEYS:
            s.ok(f"palette {p.stem}.{key}", key in data, f"missing {key}")
        s.eq(f"palette {p.stem} kind folder", data.get("kind"), p.parent.name)
        s.eq(f"palette {p.stem} name file", data.get("name"), p.stem)
        label = data.get("label")
        s.ok(f"palette {p.stem} label string", isinstance(label, str) and bool(label.strip()), repr(label))
        if isinstance(label, str):
            s.eq(
                f"palette {p.stem} label parity",
                re.sub(r"[^a-z0-9]", "", label.lower()),
                p.stem,
            )
        for key in COLOR_KEYS:
            val = data.get(key)
            s.ok(
                f"palette {p.stem}.{key} hex",
                isinstance(val, str) and bool(HEX.match(val)),
                repr(val),
            )
        by_name[p.stem] = data
    return by_name


def register(s) -> None:
    palettes = sorted((SHELL / "themes").rglob("*.json"))
    s.ok("palette files", len(palettes) >= 11, f"count {len(palettes)}")
    by_name = _palette_checks(s, palettes)
    names = sorted(by_name)
    s.ok("monochrome present", "monochrome" in names)
    s.ok("blood present", "blood" in names)
    s.ok("mocha present", "mocha" in names)
    s.ok("macchiato present", "macchiato" in names)

    # Theme.presets must mirror the JSON files used by the shell.
    presets = _theme_presets()
    s.ok("Theme.presets parsed", len(presets) >= 11, str(len(presets)))
    preset_by_key = {(p.get("kind"), p.get("name")): p for p in presets}
    s.eq("Theme.presets count matches palette files", len(presets), len(palettes))
    for name, data in by_name.items():
        key = (data.get("kind"), name)
        preset = preset_by_key.get(key)
        s.ok(f"Theme.presets {key} present", preset is not None, str(sorted(preset_by_key)))
        if preset:
            s.eq(f"Theme.presets {name} label", preset.get("label"), data.get("label"))
            for field in ("bg", "surface", "fg", "accent"):
                s.eq(
                    f"Theme.presets {name} {field}",
                    str(preset.get(field, "")).lower(),
                    str(data.get(field, "")).lower(),
                )

    # Named presets also ship a compositor color table; the mapped slots must
    # agree with the shell JSON.
    lua_themes = COMP / "hyprland" / "themes"
    for name, data in by_name.items():
        kind = data.get("kind") or "dark"
        path = lua_themes / kind / f"{name}.lua"
        s.ok(f"lua theme {kind}/{name}", path.is_file(), str(path))
        if not path.is_file():
            continue
        slots = _lua_slots(path)
        bad = []
        for json_key, lua_key in LUA_KEYS.items():
            want = str(data.get(json_key, "")).lower()
            got = str(slots.get(lua_key, "")).lower()
            if got != want:
                bad.append(f"{json_key}->{lua_key}: json {want or '?'} != lua {got or '?'}")
        s.ok(f"theme parity {kind}/{name}", not bad, "; ".join(bad))

    # The checked-in example must be a valid, host-independent config fixture.
    example_path = ROOT / "config.example.json"
    s.exists(example_path)
    try:
        example = json.loads(example_path.read_text(encoding="utf-8"))
        err = ""
    except (OSError, json.JSONDecodeError) as e:
        example = None
        err = str(e)
    s.ok("config.example.json valid JSON", not err, err)
    if example is not None:
        _validate_config(s, "config.example", example)
        ap = example.get("appearance") if isinstance(example, dict) else None
        if isinstance(ap, dict) and "fontPx" in ap:
            s.eq("config.example fontPx default", ap["fontPx"], 13)
        svc = example.get("services") if isinstance(example, dict) else None
        if isinstance(svc, dict) and "budsMac" in svc:
            s.ok("config.example budsMac not empty placeholder", bool(svc["budsMac"]), str(svc["budsMac"]))

    idle_zero = _Probe()
    _validate_config(
        idle_zero,
        "idle-zero fixture",
        {"idle": {"dimMin": 0, "lockMin": 0, "dpmsMin": 0, "sleepMin": 0, "hibernateMin": 0}},
    )
    s.ok("config schema allows explicit idle 0", not idle_zero.failed, "; ".join(idle_zero.failed))
    idle_neg = _Probe()
    _validate_config(idle_neg, "idle-negative fixture", {"idle": {"dimMin": -1}})
    s.ok(
        "config schema rejects negative idle",
        any("idle.dimMin" in line for line in idle_neg.failed),
        "; ".join(idle_neg.failed),
    )

    # luac/lua/niri are only present on a machine that runs those configs. A
    # missing tool is reported as skipped rather than counted green or red.
    luac = shutil.which("luac")
    if not luac:
        s.skip("luac", "not installed")
    else:
        lua_files = sorted((COMP / "hyprland").rglob("*.lua"))
        s.ok("hypr lua files", len(lua_files) > 5, f"count {len(lua_files)}")
        for p in lua_files:
            r = _luac(p)
            s.ok(f"luac {p.relative_to(ROOT)}", r.returncode == 0, (r.stderr or r.stdout or "")[-300:])

    niri = shutil.which("niri")
    if not niri:
        s.skip("niri", "not installed")
    else:
        kdl = COMP / "niri" / "config.kdl"
        r = run(["niri", "validate", "-c", str(kdl)])
        s.ok("niri validate repo", r.returncode == 0, ((r.stderr or "") + (r.stdout or ""))[-500:])

    lua = shutil.which("lua")
    if not lua:
        s.skip("lua", "not installed")
    else:
        dump = r"""
local keys = {}
local shots = {}
local locked = {}
local function dummy()
    return setmetatable({}, {
        __call = function() return dummy() end,
        __index = function(_, k)
            if k == "exec_cmd" then
                return function(cmd)
                    shots[#shots + 1] = tostring(cmd)
                    return dummy()
                end
            end
            return dummy()
        end,
    })
end
hl = dummy()
function hl.bind(key, _, opts)
    keys[#keys + 1] = key
    if type(opts) == "table" and opts.locked then
        locked[#locked + 1] = key
    end
end
package.path = "./?.lua;" .. package.path
dofile("modules/binds.lua")
for _, k in ipairs(keys) do
    io.write("K ", k, "\n")
end
for _, c in ipairs(shots) do
    io.write("C ", c, "\n")
end
for _, k in ipairs(locked) do
    io.write("L ", k, "\n")
end
"""
        r = run(["lua", "-e", dump], cwd=str(COMP / "hyprland"))
        hypr_keys = []
        hypr_cmds = []
        hypr_locked = []
        for ln in (r.stdout or "").splitlines():
            if ln.startswith("K "):
                hypr_keys.append(ln[2:].strip())
            elif ln.startswith("C "):
                hypr_cmds.append(ln[2:].strip())
            elif ln.startswith("L "):
                hypr_locked.append(ln[2:].strip())
        s.eq("hypr binds dump exit", r.returncode, 0)
        s.ok("hypr binds listed", len(hypr_keys) >= 20, (r.stderr or "")[-300:] or str(hypr_keys[:8]))
        s.ok("hypr region shot Print", "Print" in hypr_keys, str(hypr_keys[-15:]))
        s.ok("hypr region shot Super+Shift+S", "SUPER + SHIFT + S" in hypr_keys, str(hypr_keys))
        s.ok(
            "hyprshot region in binds",
            any("hyprshot -m region" in c for c in hypr_cmds),
            str(hypr_cmds[-8:]),
        )
        s.ok("hypr Super+O logout", "SUPER + O" in hypr_keys, str(hypr_keys))
        s.ok(
            "hypr Super+O ends session",
            any("logout" in c for c in hypr_cmds),
            str(hypr_cmds[-8:]),
        )
        s.ok("hypr Super+O while locked", "SUPER + O" in hypr_locked, str(hypr_locked))

    niri_keys = []
    niri_shift_s = False
    niri_logout = False
    niri_logout_locked = False
    for line in (COMP / "niri" / "config" / "keybinds.kdl").read_text(encoding="utf-8").splitlines():
        t = line.strip()
        if not t or t.startswith("//") or t.startswith("binds") or t.startswith("}"):
            continue
        if "{" not in t:
            continue
        key = t.split("{", 1)[0].strip().split()[0]
        niri_keys.append(key)
        if key == "Mod+Shift+S" and "screenshot" in t:
            niri_shift_s = True
        if key == "Mod+O" and "logout" in t:
            niri_logout = True
            if "allow-when-locked=true" in t:
                niri_logout_locked = True
    s.ok("niri binds listed", "Mod+Tab" in niri_keys, str(niri_keys[:12]))
    s.ok("niri region shot Print", "Print" in niri_keys, str(niri_keys))
    s.ok("niri region shot Super+Shift+S", niri_shift_s, str(niri_keys))
    s.ok("niri Super+O logout", niri_logout, str(niri_keys))
    s.ok("niri Super+O while locked", niri_logout_locked, "Mod+O missing allow-when-locked")

    for script in (
        SHELL / "scripts" / "tanjun-paint.py",
        SHELL / "scripts" / "tanjun-pam.py",
        ROOT / "tests" / "run.py",
    ):
        s.exists(script)
        try:
            py_compile.compile(str(script), doraise=True)
            err = ""
        except py_compile.PyCompileError as e:
            err = str(e)
        s.ok(f"py_compile {script.relative_to(ROOT)}", not err, err)

    s.exists(SCRIPTS / "setup.sh")
    s.exists(SHELL / "shell.qml")
    s.exists(SHELL / "services" / "qmldir")
