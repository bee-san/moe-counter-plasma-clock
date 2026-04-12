#!/usr/bin/env python3

from __future__ import annotations

import argparse
import json
import shutil
import tarfile
import tempfile
import zipfile
from datetime import datetime, timezone
from pathlib import Path

from PIL import Image


IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".gif", ".webp"}
DIGIT_KEYS = [str(number) for number in range(10)]
SEPARATOR_KEYS = ["separator", "colon", "_separator", "_colon", "dot", "_dot"]
START_KEYS = ["_start", "start"]
END_KEYS = ["_end", "end"]
DEFAULT_OUTPUT = Path(__file__).resolve().parent.parent / "contents" / "assets" / "themes"
DEFAULT_QML_MANIFEST_OUTPUT = Path(__file__).resolve().parent.parent / "contents" / "ui" / "lib" / "GeneratedThemeManifest.js"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Copy Moe-Counter theme assets into the plasmoid package and regenerate manifest.json."
    )
    parser.add_argument(
        "source",
        help="Path to a Moe-Counter checkout, an extracted archive root, a theme directory, or a .zip/.tar archive.",
    )
    parser.add_argument(
        "--output",
        default=str(DEFAULT_OUTPUT),
        help=f"Destination directory for vendored themes. Defaults to {DEFAULT_OUTPUT}.",
    )
    parser.add_argument(
        "--qml-manifest-output",
        default=str(DEFAULT_QML_MANIFEST_OUTPUT),
        help=f"Destination file for the generated QML manifest module. Defaults to {DEFAULT_QML_MANIFEST_OUTPUT}.",
    )
    return parser.parse_args()


def looks_like_theme_root(path: Path) -> bool:
    if not path.is_dir():
        return False

    for child in path.iterdir():
        if not child.is_dir():
            continue

        if any(grandchild.is_file() and grandchild.suffix.lower() in IMAGE_EXTENSIONS for grandchild in child.iterdir()):
            return True

    return False


def extract_archive(source: Path) -> Path:
    temp_dir = Path(tempfile.mkdtemp(prefix="moe-counter-themes-"))

    if zipfile.is_zipfile(source):
        with zipfile.ZipFile(source) as archive:
            archive.extractall(temp_dir)
        return temp_dir

    if tarfile.is_tarfile(source):
        with tarfile.open(source) as archive:
            archive.extractall(temp_dir)
        return temp_dir

    raise ValueError(f"Unsupported archive format: {source}")


def locate_theme_root(source: Path) -> tuple[Path, Path | None]:
    cleanup_root: Path | None = None
    candidate = source

    if source.is_file():
        cleanup_root = extract_archive(source)
        candidate = cleanup_root

    candidates = [
        candidate / "assets" / "theme",
        candidate / "theme",
        candidate,
    ]

    for current in candidates:
        if looks_like_theme_root(current):
            return current, cleanup_root

    for current in candidate.rglob("*"):
        if current.is_dir() and looks_like_theme_root(current):
            return current, cleanup_root

    if cleanup_root is not None:
        shutil.rmtree(cleanup_root, ignore_errors=True)

    raise ValueError(f"Could not locate a Moe-Counter theme directory under {source}")


def build_glyph_entry(theme_name: str, file_path: Path) -> dict[str, object]:
    with Image.open(file_path) as image:
        width, height = image.size

    return {
        "path": f"{theme_name}/{file_path.name}",
        "width": width,
        "height": height,
        "extension": file_path.suffix.lower().lstrip("."),
    }


def build_manifest(theme_root: Path) -> dict[str, object]:
    themes: dict[str, object] = {}

    for order, theme_dir in enumerate(sorted(path for path in theme_root.iterdir() if path.is_dir())):
        glyphs: dict[str, dict[str, object]] = {}

        for file_path in sorted(theme_dir.iterdir()):
            if not file_path.is_file() or file_path.suffix.lower() not in IMAGE_EXTENSIONS:
                continue

            glyphs[file_path.stem] = build_glyph_entry(theme_dir.name, file_path)

        missing_digits = [digit for digit in DIGIT_KEYS if digit not in glyphs]
        available_specials = sorted(key for key in glyphs.keys() if key not in DIGIT_KEYS)

        def first_special(keys: list[str]) -> dict[str, object] | None:
            for key in keys:
                if key in glyphs:
                    return {"key": key, **glyphs[key]}
            return None

        max_digit_aspect_ratio = 0.0
        for digit in DIGIT_KEYS:
            glyph = glyphs.get(digit)
            if not glyph or not glyph["height"]:
                continue
            max_digit_aspect_ratio = max(max_digit_aspect_ratio, glyph["width"] / glyph["height"])

        themes[theme_dir.name] = {
            "id": theme_dir.name,
            "display_name": theme_dir.name,
            "order": order,
            "glyphs": glyphs,
            "specials": {
                "separator": first_special(SEPARATOR_KEYS),
                "start": first_special(START_KEYS),
                "end": first_special(END_KEYS),
            },
            "available_specials": available_specials,
            "validation": {
                "valid": len(missing_digits) == 0,
                "missing_digits": missing_digits,
            },
            "metrics": {
                "max_digit_aspect_ratio": round(max_digit_aspect_ratio or 1.0, 6),
            },
        }

    return {
        "version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "default_theme": "moebooru",
        "themes": themes,
    }


def write_qml_manifest(manifest: dict[str, object], qml_manifest_output: Path) -> None:
    qml_manifest_output.parent.mkdir(parents=True, exist_ok=True)
    qml_manifest_output.write_text(
        ".pragma library\n\nvar manifest = "
        + json.dumps(manifest, indent=2, sort_keys=True)
        + ";\n",
        encoding="utf-8",
    )


def sync_theme_assets(theme_root: Path, output_dir: Path, qml_manifest_output: Path) -> None:
    output_dir.mkdir(parents=True, exist_ok=True)

    for child in output_dir.iterdir():
        if child.is_dir():
            shutil.rmtree(child)
        elif child.name == "manifest.json":
            child.unlink()

    for theme_dir in sorted(path for path in theme_root.iterdir() if path.is_dir()):
        shutil.copytree(theme_dir, output_dir / theme_dir.name)

    manifest = build_manifest(theme_root)
    manifest_path = output_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    write_qml_manifest(manifest, qml_manifest_output)


def main() -> int:
    args = parse_args()
    source = Path(args.source).expanduser().resolve()
    output = Path(args.output).expanduser().resolve()
    qml_manifest_output = Path(args.qml_manifest_output).expanduser().resolve()

    theme_root, cleanup_root = locate_theme_root(source)

    try:
        sync_theme_assets(theme_root, output, qml_manifest_output)
    finally:
        if cleanup_root is not None:
            shutil.rmtree(cleanup_root, ignore_errors=True)

    print(f"Synced themes from {theme_root} to {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
