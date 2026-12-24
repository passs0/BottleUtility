<p align="center">
  <img src="assets/icon_mac.png" width="160" height="160" alt="Bottle Utility Icon" />
</p>

<h1 align="center">Bottle Utility</h1>

<p align="center">
  An in-place patcher for CrossOver on Apple Silicon. Upgrades GStreamer (with FFmpeg), DXMT, DXVK, and bottle tweaks without duplicating <code>CrossOver.app</code>.
</p>

<p align="center">
  <a href="https://github.com/passs0/bottle-utility/releases/latest"><img src="https://img.shields.io/github/v/release/passs0/bottle-utility?label=Latest%20Release&color=007AFF" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/macOS-13.0%2B%20%7C%20Apple%20Silicon-black?logo=apple" alt="macOS 13.0+" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT License" /></a>
</p>

<p align="center">
  <img src="assets/preview.png" width="480" alt="Bottle Utility — Runtime Patcher" />
  &nbsp;
  <img src="assets/preview-tweaks.png" width="480" alt="Bottle Utility — Tweaks & FSR 4 Model" />
</p>

---

## What it does

- **In-place patching & one-click undo:** Detects CrossOver and CrossOver Preview, skips components that are already up to date, backs up stock GStreamer, DXMT, DXVK, and D3DMetal before patching, and provides **Undo All Patches…** to revert cleanly.
- **GStreamer + FFmpeg:** Installs [`Sikarugir-App/gstreamer`](https://github.com/Sikarugir-App/gstreamer) and links `winegstreamer.so` to fix broken or frozen UE4/UE5 cutscenes.
- **DXMT, DXVK & D3DMetal:** Pulls the latest [`3Shain/dxmt`](https://github.com/3Shain/dxmt) and optional [`Gcenx/DXVK-macOS`](https://github.com/Gcenx/DXVK-macOS) releases, and lets you upgrade or restore CrossOver's `D3DMetal.framework` from an Apple Game Porting Toolkit `.dmg`.
- **FSR 4 (FSR4Mac) & ANR:** Installs [`pikandchute/fsr4-native-macos`](https://github.com/pikandchute/fsr4-native-macos) into CrossOver's `D3DMetal.framework` and configures bottles so games with DLSS use native FSR 4 on Apple Silicon (macOS 26+), with release tracking, an **FSR 4 Model** picker (`Auto`, `Full`, `Lite`, `Reduced Grid`, `Lite Lossy`), one-toggle **ANR Frame Generation (2×/3×)** runtime installation, and one-click removal.
- **Optimizations:** Toggles NVIDIA RTX (`0x10DE`) D3DMetal spoofing, Metal Performance HUD (`MTL_HUD_ENABLED=1`), macOS Game Mode, `WINEMSYNC=1`, `ROSETTA_ADVERTISE_AVX=1`, Fullscreen Cursor Lock (`CaptureDisplaysForFullscreen=Y`), dynamic macOS sound output following (`notproton-audio`), and the UE5 Nanite Apple7 (M1) D3DMetal bridge (`ue5-d3dmetal-apple7`) for existing and new bottles.
- **Cache cleanup:** Inspects and clears D3DMetal shader caches and GStreamer registries.

## How it compares

| | Bottle Utility | CXPatcher | Stock CrossOver |
| --- | --- | --- | --- |
| **Patches in-place (no app duplicate)** | Yes | No (clones app) | n/a |
| **One-click backup & undo** | Yes | No | n/a |
| **GStreamer + DXMT + DXVK + D3DMetal** | Yes | Yes | Stock versions |
| **FSR 4 & ANR Frame Gen (macOS 26+)** | Yes | No | No |
| **Per-bottle tweaks & cache cleanup** | Yes | Limited | Manual |

**Where Bottle Utility falls short:**
- Apple Silicon only; no Intel Mac support.
- Requires CrossOver (or CrossOver Preview) already installed.
- Ad-hoc signed, not notarized with a Developer ID yet.

## Standalone Game Fixes

Game-specific fix scripts live separately in [`Addons/`](Addons/) rather than inside the app. Run them on demand in Terminal:

- **Resident Evil Requiem (RE9):**
  ```zsh
  tmp=$(mktemp -d) && curl -fsSL https://github.com/passs0/bottle-utility/archive/refs/heads/main.tar.gz | tar -xz -C "$tmp" --strip-components=3 bottle-utility-main/Addons/RE9-CrossOver-Fix && zsh "$tmp/install.sh" && rm -rf "$tmp"
  ```
- **Silent Hill 2 Remake (GOG):**
  ```zsh
  tmp=$(mktemp -d) && curl -fsSL https://github.com/passs0/bottle-utility/archive/refs/heads/main.tar.gz | tar -xz -C "$tmp" --strip-components=3 bottle-utility-main/Addons/SH2R-CrossOver-Fix && zsh "$tmp/install.sh" && rm -rf "$tmp"
  ```

## Install

Download **`BottleUtility-v2.10.0.dmg`** from [Releases](https://github.com/passs0/bottle-utility/releases/latest) and drag `Bottle Utility.app` to `/Applications`.

If Gatekeeper blocks the first launch:
```zsh
xattr -cr "/Applications/Bottle Utility.app"
```

Or build from source:
```zsh
git clone https://github.com/passs0/bottle-utility.git && cd bottle-utility
./build.sh
cp -R "build/Bottle Utility.app" /Applications/
```

## Credits

Inspired by [CXPatcher](https://github.com/italomandara/CXPatcher) and [Procyon](https://github.com/italomandara/Procyon) by [@italomandara](https://github.com/italomandara), [fsr4-native-macos](https://github.com/pikandchute/fsr4-native-macos) by [@pikandchute](https://github.com/pikandchute), [HedgehogWSI](https://github.com/masterhej/HedgehogWSI) by [@masterhej](https://github.com/masterhej) (decoupled MoltenVK / DXMT async presenter patches & `CX_LIBVULKAN` CrossOver integration), [Alloy](https://github.com/FlakeIdea/alloy) by [@FlakeIdea](https://github.com/FlakeIdea) (`BGR10A2` Direct scanout DXMT patch), [notproton-audio](https://github.com/woahitsraj/notproton-audio) by [@woahitsraj](https://github.com/woahitsraj), [ue5-d3dmetal-apple7](https://github.com/MRFOX1230/ue5-d3dmetal-apple7) by [@MRFOX1230](https://github.com/MRFOX1230), [3Shain/dxmt](https://github.com/3Shain/dxmt), [Sikarugir-App/gstreamer](https://github.com/Sikarugir-App/gstreamer), and [Gcenx/DXVK-macOS](https://github.com/Gcenx/DXVK-macOS).

Built with [Google Antigravity](https://antigravity.google) — 100% AI-written code and UI, steered and tested by hand.

## License

[MIT](LICENSE)
