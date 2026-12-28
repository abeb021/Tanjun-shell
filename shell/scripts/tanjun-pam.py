#!/usr/bin/env python3
"""Install lock PAM into ~/.config/tanjun/pam. Refuse world/group-writable files."""
from __future__ import annotations

import os
import stat
import sys
import tempfile
from pathlib import Path

NAMES = ("password.conf", "fingerprint.conf")


def world_or_group_writable(path: Path) -> bool:
    try:
        mode = path.stat().st_mode
    except OSError:
        return False
    return bool(mode & (stat.S_IWGRP | stat.S_IWOTH))


def _unsafe_mode(st: os.stat_result) -> bool:
    return bool(st.st_mode & (stat.S_IWGRP | stat.S_IWOTH))


def _trusted_owner(st: os.stat_result) -> bool:
    # PAM files are trusted like sudoers: the owner must be root or the user
    # installing/using them. Root itself is allowed to validate anything.
    euid = os.geteuid()
    if euid == 0:
        return True
    return st.st_uid in (0, euid)


def _valid_dir(path: Path) -> bool:
    try:
        st = path.lstat()
    except OSError:
        return False
    if stat.S_ISLNK(st.st_mode) or not stat.S_ISDIR(st.st_mode):
        return False
    if _unsafe_mode(st) or not _trusted_owner(st):
        return False
    return True


def _read_source(path: Path) -> bytes | None:
    try:
        lst = path.lstat()
    except OSError:
        return None
    if stat.S_ISLNK(lst.st_mode) or not stat.S_ISREG(lst.st_mode):
        return None
    if _unsafe_mode(lst) or not _trusted_owner(lst):
        return None
    flags = os.O_RDONLY
    if hasattr(os, "O_NOFOLLOW"):
        flags |= os.O_NOFOLLOW
    try:
        fd = os.open(path, flags)
    except OSError:
        return None
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):
            return None
        if _unsafe_mode(st) or not _trusted_owner(st):
            return None
        with os.fdopen(fd, "rb") as f:
            fd = -1
            return f.read()
    except OSError:
        return None
    finally:
        if fd >= 0:
            os.close(fd)


def _dest_dir_ok(path: Path) -> bool:
    try:
        st = path.lstat()
    except FileNotFoundError:
        return True
    except OSError:
        return False
    if stat.S_ISLNK(st.st_mode) or not stat.S_ISDIR(st.st_mode):
        return False
    if _unsafe_mode(st) or not _trusted_owner(st):
        return False
    return True


def _dest_file_ok(path: Path) -> bool:
    try:
        st = path.lstat()
    except FileNotFoundError:
        return True
    except OSError:
        return False
    if stat.S_ISLNK(st.st_mode) or not stat.S_ISREG(st.st_mode):
        return False
    if _unsafe_mode(st) or not _trusted_owner(st):
        return False
    return True


def install(src_dir: Path, dest_dir: Path) -> Path | None:
    src_dir = Path(src_dir)
    dest_dir = Path(dest_dir)
    if not _valid_dir(src_dir):
        return None

    # Validate and read every source before touching the destination so a bad
    # second file cannot leave a half-installed PAM directory behind.
    payloads: dict[str, bytes] = {}
    for name in NAMES:
        data = _read_source(src_dir / name)
        if data is None:
            return None
        payloads[name] = data

    if not _dest_dir_ok(dest_dir):
        return None
    for name in NAMES:
        if not _dest_file_ok(dest_dir / name):
            return None

    try:
        dest_dir.mkdir(parents=True, mode=0o700, exist_ok=True)
        dest_dir.chmod(0o700)
    except OSError:
        return None

    staged: list[tuple[str, Path] | None] = []
    try:
        for name in NAMES:
            fd, tmp = tempfile.mkstemp(prefix=f".{name}.", dir=str(dest_dir))
            try:
                with os.fdopen(fd, "wb") as f:
                    fd = -1
                    f.write(payloads[name])
            finally:
                if fd >= 0:
                    os.close(fd)
            os.chmod(tmp, 0o600)
            staged.append((tmp, dest_dir / name))
        for i, item in enumerate(staged):
            if item is None:
                continue
            tmp, dest = item
            os.replace(tmp, dest)
            staged[i] = None
    except OSError:
        return None
    finally:
        for item in staged:
            if item is None:
                continue
            try:
                os.unlink(item[0])
            except OSError:
                pass
    return dest_dir


def main() -> int:
    if len(sys.argv) < 2:
        return 1
    cmd = sys.argv[1]
    if cmd != "install" or len(sys.argv) < 4:
        return 1
    got = install(Path(sys.argv[2]), Path(sys.argv[3]))
    if got is None:
        return 2
    sys.stdout.write(f"{got}\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
