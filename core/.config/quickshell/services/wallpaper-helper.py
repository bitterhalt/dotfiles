#!/usr/bin/env python3
"""Wallpaper helper for swayimg and the shell's Theming settings. No interactive prompts.

`apply` sets the wallpaper and emits one JSON result; `refresh` regenerates the
Hellwal theme. Only `apply` changes the desktop. Existing Bash/Fuzzel workflows
are independent.
"""

import argparse
import fcntl
import json
import math
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile


WALL_DIR = Path.home() / ".local/share/wall"
CACHE_DIR = (
    Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    / "quickshell-wallpaper"
)
SETTINGS_FILE = (
    Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    / "quickshell-settings.json"
)


def emit(record):
    print(json.dumps(record, ensure_ascii=True), flush=True)


def run(cmd, timeout=120):
    """Keep command output out of the JSON protocol and propagate failures."""
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if result.returncode:
        detail = result.stderr.strip()[-1500:]
        raise RuntimeError(f"{cmd[0]} failed" + (f": {detail}" if detail else ""))
    return result.stdout


def resolution(outputs):
    sizes = []
    for output in outputs.values():
        index = output.get("current_mode")
        modes = output.get("modes", [])
        if isinstance(index, int) and 0 <= index < len(modes):
            mode = modes[index]
            sizes.append((int(mode["width"]), int(mode["height"])))
    if not sizes:
        raise ValueError("No active Niri output found")
    return max(sizes, key=lambda size: size[0] * size[1])


def dark_offset(value):
    try:
        offset = float(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError(
            "dark offset must be between 0 and 1"
        ) from error
    if not math.isfinite(offset) or not 0 <= offset <= 1:
        raise argparse.ArgumentTypeError("dark offset must be between 0 and 1")
    return offset


def static_background(value):
    if not re.fullmatch(r"#[0-9a-fA-F]{6}", value):
        raise argparse.ArgumentTypeError("static background must be a #RRGGBB color")
    return value


def gray_scale(value):
    try:
        scale = float(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("grayscale must be between 0 and 1") from error
    if not math.isfinite(scale) or not 0 <= scale <= 1:
        raise argparse.ArgumentTypeError("grayscale must be between 0 and 1")
    return scale


def load_settings():
    try:
        saved = json.loads(SETTINGS_FILE.read_text())
    except (OSError, ValueError):
        return {}
    return saved if isinstance(saved, dict) else {}


def apply_saved_settings(args, saved):
    if saved.get("hellwalMode") in {"dark", "light"}:
        args.mode = saved["hellwalMode"]
    for attribute, key in (
        ("dark_offset", "hellwalDarkOffset"),
        ("bright_offset", "hellwalBrightOffset"),
        ("gray_scale", "hellwalGrayScale"),
    ):
        value = saved.get(key)
        if isinstance(value, (int, float)) and math.isfinite(value) and 0 <= value <= 1:
            setattr(args, attribute, value)
    background = saved.get("hellwalBackgroundColor")
    if (
        saved.get("hellwalBackgroundMode") == "fixed"
        and isinstance(background, str)
        and re.fullmatch(r"#[0-9a-fA-F]{6}", background)
    ):
        args.static_background = background


def apply_wallpaper(
    source,
    hellwal=False,
    mode="dark",
    dark_offset_value=0,
    bright_offset_value=0,
    static_background_value=None,
    gray_scale_value=0,
):
    source = source.expanduser().resolve(strict=True)
    if not source.is_file():
        raise ValueError("Selected wallpaper is not a file")
    if mode not in {"dark", "light"}:
        raise ValueError("Hellwal mode must be dark or light")
    if (
        not math.isfinite(dark_offset_value)
        or not 0 <= dark_offset_value <= 1
        or not math.isfinite(bright_offset_value)
        or not 0 <= bright_offset_value <= 1
    ):
        raise ValueError("Hellwal offsets must be between 0 and 1")
    width, height = resolution(json.loads(run(["niri", "msg", "-j", "outputs"])))
    WALL_DIR.mkdir(parents=True, exist_ok=True)
    wallpaper = WALL_DIR / "wallpaper.png"
    lockscreen = WALL_DIR / "lockscreen.png"
    # Generate both before replacing the files used by login and the locker.
    with tempfile.TemporaryDirectory(prefix=".setbg-", dir=WALL_DIR) as temporary:
        staged = Path(temporary)
        run(
            [
                "magick",
                str(source) + "[0]",
                "-auto-orient",
                "-resize",
                f"{width}x{height}^",
                "-gravity",
                "center",
                "-extent",
                f"{width}x{height}",
                str(staged / "wallpaper.png"),
            ]
        )
        run(
            [
                "magick",
                str(staged / "wallpaper.png"),
                "-blur",
                "0x55",
                "-modulate",
                "80",
                str(staged / "lockscreen.png"),
            ]
        )
        os.replace(staged / "wallpaper.png", wallpaper)
        os.replace(staged / "lockscreen.png", lockscreen)
    run(
        [
            "awww",
            "img",
            str(wallpaper),
            "--transition-type=any",
            "--transition-step=60",
            "--transition-fps=60",
            "--transition-duration=.7",
        ]
    )
    run(["awww", "img", "-n", "overview", str(lockscreen), "--transition-type=none"])
    if hellwal:
        refresh_hellwal(
            wallpaper,
            mode,
            dark_offset_value,
            bright_offset_value,
            static_background_value,
            gray_scale_value,
        )


def refresh_hellwal(
    source=None,
    mode="dark",
    dark_offset_value=0,
    bright_offset_value=0,
    static_background_value=None,
    gray_scale_value=0,
):
    """Regenerate the theme from the current wallpaper without changing it."""
    source = source or WALL_DIR / "wallpaper.png"
    if not source.is_file():
        raise ValueError("No current wallpaper is available")
    if mode not in {"dark", "light"}:
        raise ValueError("Hellwal mode must be dark or light")
    if (
        not math.isfinite(dark_offset_value)
        or not 0 <= dark_offset_value <= 1
        or not math.isfinite(bright_offset_value)
        or not 0 <= bright_offset_value <= 1
    ):
        raise ValueError("Hellwal offsets must be between 0 and 1")
    if not math.isfinite(gray_scale_value) or not 0 <= gray_scale_value <= 1:
        raise ValueError("Grayscale must be between 0 and 1")
    command = [
        "hellwal",
        "-i",
        str(source),
        "--comfort-mode",
        "--" + mode,
        "--dark-offset",
        str(dark_offset_value),
        "--bright-offset",
        str(bright_offset_value),
        "--gray-scale",
        str(gray_scale_value),
    ]
    if static_background_value:
        command.extend(["--static-background", static_background_value])
    run(command, timeout=180)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    apply = commands.add_parser("apply", help="Set wallpaper and blurred lockscreen")
    apply.add_argument("path", type=Path)
    apply.add_argument("--hellwal", action="store_true")
    apply.add_argument("--mode", choices=("dark", "light"), default="dark")
    apply.add_argument("--dark-offset", type=dark_offset, default=0)
    apply.add_argument("--bright-offset", type=dark_offset, default=0)
    apply.add_argument("--gray-scale", type=gray_scale, default=0)
    apply.add_argument("--static-background", type=static_background)
    apply.add_argument(
        "--settings",
        action="store_true",
        help="Read Hellwal options from quickshell-settings.json",
    )
    refresh = commands.add_parser(
        "refresh", help="Regenerate Hellwal from the current wallpaper"
    )
    refresh.add_argument("--mode", choices=("dark", "light"), default="dark")
    refresh.add_argument("--dark-offset", type=dark_offset, default=0)
    refresh.add_argument("--bright-offset", type=dark_offset, default=0)
    refresh.add_argument("--gray-scale", type=gray_scale, default=0)
    refresh.add_argument("--static-background", type=static_background)
    refresh.add_argument(
        "--settings",
        action="store_true",
        help="Read Hellwal options from quickshell-settings.json",
    )
    args = parser.parse_args()
    if args.settings:
        apply_saved_settings(args, load_settings())
    try:
        if args.command == "apply":
            CACHE_DIR.mkdir(parents=True, exist_ok=True)
            with (CACHE_DIR / "apply.lock").open("w") as lock:
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    raise RuntimeError(
                        "Another wallpaper change is still running"
                    ) from None
                apply_wallpaper(
                    args.path,
                    args.hellwal,
                    args.mode,
                    args.dark_offset,
                    args.bright_offset,
                    args.static_background,
                    args.gray_scale,
                )
        else:
            CACHE_DIR.mkdir(parents=True, exist_ok=True)
            with (CACHE_DIR / "apply.lock").open("w") as lock:
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    raise RuntimeError(
                        "Another wallpaper change is still running"
                    ) from None
                refresh_hellwal(
                    mode=args.mode,
                    dark_offset_value=args.dark_offset,
                    bright_offset_value=args.bright_offset,
                    static_background_value=args.static_background,
                    gray_scale_value=args.gray_scale,
                )
        emit({"ok": True})
        return 0
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        emit({"ok": False, "error": str(error)})
        return 1


if __name__ == "__main__":
    # Let subprocess.run clean up a running conversion when the helper is stopped.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    raise SystemExit(main())
