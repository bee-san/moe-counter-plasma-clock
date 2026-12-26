# Moe Counter Plasma 6 Desktop Clock

[![Discord](https://img.shields.io/discord/754001738184392704?logo=discord&label=Discord)](https://characterdictionary.tokyo/discord)

`com.bee.moecounterclock` is a standalone Plasma 6 plasmoid that renders Moe-Counter digit themes locally in QML. It vendors the upstream theme asset catalog and replaces the original Node/Express/SVG server with a Plasma-native clock renderer.

This widget is part of the desktop setup documented at [skerritt.blog/my-moe-desktop-rice-2026/](https://skerritt.blog/my-moe-desktop-rice-2026/).

## Features

- Desktop-first Plasma 6 clock widget with no popup or click action in v1
- Local QML rendering driven by `org.kde.plasma.clock.Clock`
- Minimal appearance settings: theme, seconds, and time format mode
- Runtime theme manifest so QML never scans asset directories
- Theme fallback to `moebooru` when a saved theme is missing or invalid
- Blank spacing fallback for themes that do not ship a separator glyph

## Installing

Clone the repo and install the plasmoid locally:

```bash
kpackagetool6 -t Plasma/Applet -i .
```

Upgrade an existing install with:

```bash
kpackagetool6 -t Plasma/Applet -u .
```

The widget appears in the Plasma widget picker as `Moe Counter Clock`.

## Project Layout

- `metadata.json`: plasmoid metadata for `com.bee.moecounterclock`
- `contents/ui/main.qml`: clock renderer
- `contents/config/main.xml`: KConfig schema
- `contents/config/config.qml`: Plasma config model
- `contents/ui/configAppearance.qml`: appearance settings page
- `contents/assets/themes/`: vendored Moe-Counter theme files and `manifest.json`
- `scripts/sync_themes.py`: asset sync and manifest generation helper

## Syncing Upstream Themes

Run the sync script against any of the following:

- a Moe-Counter checkout root
- an extracted archive root
- a direct `assets/theme` directory
- a `.zip` or `.tar` archive containing the upstream tree

```bash
python3 scripts/sync_themes.py /path/to/Moe-Counter
```

The script copies theme directories into `contents/assets/themes/` and regenerates `contents/assets/themes/manifest.json` with glyph metadata, separator detection, and validation status.

## Local Validation

```bash
mkdir -p /tmp/moe-clock-kpkg
kpackagetool6 -t Plasma/Applet -p /tmp/moe-clock-kpkg -i "$PWD"
kpackagetool6 -t Plasma/Applet -p /tmp/moe-clock-kpkg -l
```

Install locally with:

```bash
kpackagetool6 -t Plasma/Applet -i .
```

## Asset Attribution

Widget code in this repository is MIT-licensed. Bundled theme assets are vendored from the upstream Moe-Counter project by `journey-ad` and should retain their original attribution and usage permission terms from the creator. Vendoring assumes you have the creator's permission to redistribute the upstream theme files.
