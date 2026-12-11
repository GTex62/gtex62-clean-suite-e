# gtex62-clean-suite-e

`gtex62-clean-suite-e` is the core-native conversion of gtex62-clean-suite, built
for the shared [`gtex62-core`](https://github.com/GTex62/gtex62-core) engine
model. It was the first legacy suite ported to the model established by
gtex62-osa.

Clean-Suite-E is a set of transparent Conky windows: monitor, ambient, and media
chassis, plus calendar, notes, and pfSense standalones. The suite owns the visual
language and panel composition. The engine owns the runtime model, provider
orchestration, normalized cache, and shared setup.

Requires `gtex62-core` `>=1.0,<2.0`.

## Table of Contents

- [Purpose](#purpose)
- [Screenshots / Design References](#screenshots--design-references)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Runtime Model](#runtime-model)
- [Repository Layout](#repository-layout)
- [Panel Map](#panel-map)
- [Customization](#customization)
  - [Monitor placement](#monitor-placement)
  - [Palette](#palette)
- [Troubleshooting](#troubleshooting)
- [What Changed from clean-suite](#what-changed-from-clean-suite)
- [License](#license)

## Purpose

The older gtex62 suites are self-contained: each suite carries its own config
examples, cache helpers, fonts, icons, provider scripts, and diagnostics.
Clean-Suite-E uses the newer engine split:

- `gtex62-core` owns shared runtime behavior and machine-specific setup.
- `gtex62-shared-assets` owns reusable fonts, wallpapers, icons, and shared
  data assets.
- `gtex62-clean-suite-e` owns only suite-specific layout, drawing, suite view
  models, documentation, and Conky entrypoints.

General architecture, provider contracts, cache roots, and bootstrap behavior
are documented in [`gtex62-core`](https://github.com/GTex62/gtex62-core). This
README keeps the suite-level facts close at hand without copying the engine
manual.

## Screenshots / Design References

![gtex62-clean-suite-e — full suite layout](screenshots/clean-suite-e-main.png)

*The full suite — monitor, ambient, and media chassis, plus the calendar, notes,
and pfSense standalones — running the default palette.*

## Features

- Three chassis windows (monitor, ambient, media) and three standalone windows
  (calendar, notes, pfSense).
- System and network panels.
- Weather with 5-day forecast, METAR and TAF.
- Horizon arc with sun, moon, and visible planets.
- Now-playing arc with album art and lyrics.
- Month calendar, sticky notes, and optional pfSense VLAN flow arcs.
- Two palettes, `default` and `dark`.
- Engine-driven cache model using shared provider outputs under
  `~/.cache/gtex62-core/`.

## Requirements

Base runtime:

- Conky with Lua + Cairo support, for example `conky-all`
- `bash`, `jq`, `curl`
- `python3` (3.11 or newer recommended; `jq` and `python3` are checked at launch)
- PyEphem (`python3-ephem`) for the core astronomy provider
- `playerctl` and ImageMagick (`convert`) for the media chassis
- `lm-sensors` for CPU temperature where available

Fonts:

- Inter, JetBrainsMono Nerd Font Mono, and DejaVu Sans / DejaVu Sans Mono.

Optional data sources:

- OpenWeather API key for weather and forecast.
- Aviation station identifiers for METAR/TAF output.
- SSH target for pfSense-backed network data.
- `nvidia-smi` for NVIDIA GPU data.

Shared repositories expected next to this suite:

```text
~/.config/conky/
├── gtex62-clean-suite-e/
├── gtex62-core/
└── gtex62-shared-assets/
```

## Installation

Install system packages. Debian / Ubuntu / Mint example:

```bash
sudo apt update
sudo apt install -y conky-all jq curl python3 python3-ephem playerctl imagemagick lm-sensors fonts-dejavu fonts-inter
sudo sensors-detect || true
```

Clone the engine, shared assets, and suite into the Conky config root:

```bash
mkdir -p ~/.config/conky
cd ~/.config/conky
git clone https://github.com/GTex62/gtex62-core.git
git clone https://github.com/GTex62/gtex62-shared-assets.git
git clone https://github.com/GTex62/gtex62-clean-suite-e.git
```

Install fonts from shared assets. Run it once after cloning:

```bash
bash ~/.config/conky/gtex62-core/scripts/install-fonts.sh
```

## Quick Start

Bootstrap the runtime config:

```bash
cd ~/.config/conky/gtex62-clean-suite-e
bash scripts/bootstrap-runtime.sh
```

Edit the main local config file:

```bash
$EDITOR ~/.config/gtex62-core/site.toml
```

Then launch the suite:

```bash
bash ~/.config/conky/gtex62-clean-suite-e/scripts/start-conky.sh
```

The launcher stops any running main suite (companions such as SitRep and Doctor
keep running) and then delegates to:

```text
~/.config/conky/gtex62-core/bin/gtex62-core-launch --suite clean-e
```

## Configuration

Most local setup belongs in one file:

```text
~/.config/gtex62-core/site.toml
```

Use it for:

- API keys
- home latitude, longitude, and timezone
- primary network interface
- VLAN labels and hosts
- aviation stations
- pfSense SSH target and interface names
- lyrics library and online lookup (`[media.lyrics]`)

Domain profile files still exist under:

```text
~/.config/gtex62-core/profiles/
```

Those profiles are for domain-specific overrides. A normal install should not
require editing a pile of suite-local files.

Runtime suite binding lives at:

```text
~/.config/gtex62-core/suites/clean-e.toml
```

Optional features, both set in `~/.config/gtex62-core/core.toml`:

- **Lyrics:** set `media = true` under `[providers]`. It is off by default.
- **pfSense VLAN flow:** set `ifaces = true` under `[providers.pfsense]`. While it
  is off, the pfSense window does not come up.

## Runtime Model

Standard engine roots:

```text
config  ~/.config/gtex62-core/
data    ~/.local/share/gtex62-core/
cache   ~/.cache/gtex62-core/
assets  ~/.config/conky/gtex62-shared-assets/
```

Compatibility environment variables are still exported for older helpers, but
new code should prefer:

- `GTEX62_CONFIG_DIR`
- `GTEX62_CACHE_DIR`
- `GTEX62_CORE_DIR`
- `GTEX62_SHARED_ASSETS`
- `GTEX62_SUITE_ID`

See the core README and docs for provider schemas and cache contracts:

- [gtex62-core README](https://github.com/GTex62/gtex62-core#readme)
- [Core Architecture](https://github.com/GTex62/gtex62-core/blob/main/docs/architecture.md)

## Repository Layout

```text
gtex62-clean-suite-e/
├── suite.toml      # suite identity, entrypoints, shared asset roots
├── README.md
├── lua/
│   ├── suite/      # suite view models over engine cache
│   ├── ui/         # panel drawing
│   └── widgets/    # Conky Lua entrypoints
├── screenshots/
├── scripts/        # launch and bootstrap helpers only
├── theme/          # layout, panels, palettes, and visual theme
└── widgets/        # Conky config entrypoints
```

## Panel Map

### Chassis: Monitor (`clean-monitor`)

| Panel | Content                                                    |
| ----- | ---------------------------------------------------------- |
| SYS   | CPU model, core load, RAM, GPU, top processes              |
| NET   | Primary interface, WAN IP, throughput, VLAN gateway status |

### Chassis: Ambient (`clean-ambient`)

| Panel | Content                                                                                                                                                                          |
| ----- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| WXR   | Current conditions, 5-day forecast, METAR, TAF (SIGMET/AIRMET advisories drawn but disabled — `panels.wxr.aviation.advisories.enabled = false`, off in the legacy theme as well) |
| ORB   | Horizon arc — sun, moon, and visible planets by azimuth                                                                                                                          |
| TME   | Local clock, UTC, date                                                                                                                                                           |

### Chassis: Media (`clean-media`)

| Panel  | Content                                        |
| ------ | ---------------------------------------------- |
| MSC    | Now-playing arc, album art, title/album/artist |
| LYRICS | Current track lyrics                           |

### Standalone: Calendar (`clean-calendar`)

Month grid with nav-arrow title, weekend/today highlighting. Its own top-level
Conky instance since 2026-07-19 — the legacy widget's position is disjoint
from the ambient chassis footprint, so it can't be folded in as a sub-panel.

### Standalone: Notes (`clean-notes`)

Sticky notes read from `~/Documents/conky-notes.txt`. Standalone since
2026-07-20, for the same reason as the calendar.

### Standalone: pfSense (`clean-pfsense`) — optional

VLAN traffic flow arcs for WAN / HOME / IOT / GUEST / INFRA / CAM interfaces.
Requires pfSense reachable via SSH. Data from the core `pfsense` provider.

For pfBlockerNG stats, Pi-hole status, AP client counts, and cumulative data
totals, use the `sitrep` core utility (not part of this suite).

## Customization

Start with these files:

- [theme/clean-palettes.lua](theme/clean-palettes.lua): color schemes.
- [theme/clean-theme.lua](theme/clean-theme.lua): fonts, stroke widths, frame
  effects.
- [theme/clean-layout.lua](theme/clean-layout.lua): chassis dimensions and
  monitor targeting.
- [theme/panels.lua](theme/panels.lua): per-panel position, size, and sub-box
  geometry.

Restart the suite after editing a theme file.

### Monitor placement

Each window has its own `xinerama_head` in `theme/clean-layout.lua`. They are set
to `1`, the secondary monitor; set `0` to use the primary monitor.

### Palette

`start-conky.sh` does not prompt for a palette — launch always falls back to
the `default` palette unless overridden. Available palettes are defined in
`theme/clean-palettes.lua`. To launch with a specific palette:

```bash
GTEX62_PALETTE=dark ./scripts/start-conky.sh
```

A launcher can also choose the palette by setting `GTEX62_CONKY_PALETTE_OVERRIDE`, the
variable the other gtex62 suites honor for combined launches. A name from
`theme/clean-palettes.lua` selects that palette (it takes precedence over
`GTEX62_PALETTE`); an unknown name is ignored with a warning. The launcher can also set
the wallpaper through `GTEX62_CONKY_WALLPAPER_OVERRIDE`: a file name from the shared
wallpapers directory (applied with `feh`) or `none`. The suite never prompts for a
wallpaper, so a standalone launch leaves the desktop as it is.

Data customization belongs in `~/.config/gtex62-core/site.toml` unless the
change is truly suite-specific.

## Troubleshooting

Create any missing runtime config from core (existing files are kept):

```bash
bash scripts/bootstrap-runtime.sh
```

Check provider outputs:

```bash
find ~/.cache/gtex62-core/shared -maxdepth 3 -type f | sort
```

If a panel is blank, check the matching core provider cache first. Clean-Suite-E
panels render derived views from engine cache; they should not need suite-local
copies of provider data.

## What Changed from clean-suite

- Data collection delegated to gtex62-core providers (no local fetch scripts)
- 9 legacy Conky processes consolidated into 3 chassis (monitor/ambient/media)
  and 3 standalones (calendar/notes/pfsense)
- `apwbe` widget retired — AP status now in core `sitrep` utility
- pfSense widget draws VLAN flow only; status/totals moved to `sitrep`
- Theme split into palette / theme / layout / panels files
- Palette switchable via `GTEX62_PALETTE` (was a single fixed color scheme) —
  see [Palette](#palette)
- Astronomy uses core `astro` provider (altitude/azimuth) replacing PyEphem sky_update.py
- Monitor targeting via `xinerama_head` (no hardcoded pixel offsets)

## License

See [LICENSE](LICENSE).
