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
  <img src="assets/preview.png" width="680" alt="Bottle Utility — Runtime Patcher" />
  <br />
  <img src="assets/preview-tweaks.png" width="680" alt="Bottle Utility — Tweaks & FSR 4 Model" />
</p>

---

## What it does

- **In-place patching & one-click undo:** Detects CrossOver and CrossOver Preview, shows live patch status and toggles, backs up stock GStreamer, DXMT, DXVK, and D3DMetal before patching, and offers a footer **Undo…** menu (plus right-click context menus) to revert individual patches or **Undo All Patches…** at once.
- **Universal GStreamer + FFmpeg:** Installs [`Sikarugir-App/gstreamer`](https://github.com/Sikarugir-App/gstreamer) (universal `arm64` + `x86_64` when FEX support is present) and relinks Wine's GStreamer plugin for both Rosetta and FEX bottles to fix broken or frozen UE4/UE5 cutscenes.
- **DXMT, DXVK, MoltenVK & D3DMetal:** Pulls the latest [`3Shain/dxmt`](https://github.com/3Shain/dxmt), [`Gcenx/DXVK-macOS`](https://github.com/Gcenx/DXVK-macOS), and [`masterhej/HedgehogWSI`](https://github.com/masterhej/HedgehogWSI) decoupled MoltenVK, and lets you upgrade or restore CrossOver's D3DMetal from an Apple Game Porting Toolkit `.dmg`.
- **FSR 4 (FSR4Mac) & ANR:** Installs [`pikandchute/fsr4-native-macos`](https://github.com/pikandchute/fsr4-native-macos) into CrossOver's D3DMetal so games with DLSS use native FSR 4 on Apple Silicon (macOS 26+), with release tracking, an **FSR 4 Overlay Panel** toggle, an **FSR 4 Model** picker (`Auto`, `Full`, `Lite`, `Reduced Grid`, `Lite Lossy`), one-toggle **ANR Frame Gen (2×/3×)** runtime installation, and one-click removal.
- **System extensions & bottle tweaks:** Installs **NotProton Audio** ([`woahitsraj/notproton-audio`](https://github.com/woahitsraj/notproton-audio)) for macOS sound output routing and **UE5 Nanite Apple7 (M1)** ([`MRFOX1230/ue5-d3dmetal-apple7`](https://github.com/MRFOX1230/ue5-d3dmetal-apple7)) for M1 Nanite support; configures **macOS Game Mode** for CrossOver and game launchers; toggles **MSync + Rosetta 2 AVX**, **D3DMetal NVIDIA RTX Spoofing**, **DXMT Async Presentation (VSync Off)**, **Apple Metal Performance HUD**, and **Clamshell TV Display Fix** (`BETA`) across existing bottles; and applies **Fullscreen Cursor Lock** to both existing bottles and CrossOver's new-bottle template.
- **Cache cleanup:** Inspects and clears D3DMetal/DXMT shader caches and GStreamer registries.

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

## Install

Download **`bottle-utility-v2.13.1.dmg`** from [Releases](https://github.com/passs0/bottle-utility/releases/latest) and drag `Bottle Utility.app` to `/Applications`.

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

Inspired by [CXPatcher](https://github.com/italomandara/CXPatcher) and [Procyon](https://github.com/italomandara/Procyon) by [@italomandara](https://github.com/italomandara), [fsr4-native-macos](https://github.com/pikandchute/fsr4-native-macos) by [@pikandchute](https://github.com/pikandchute), [HedgehogWSI](https://github.com/masterhej/HedgehogWSI) by [@masterhej](https://github.com/masterhej) (decoupled MoltenVK and DXMT async presenter patches), [Alloy](https://github.com/FlakeIdea/alloy) by [@FlakeIdea](https://github.com/FlakeIdea) (direct scanout DXMT patch), [notproton-audio](https://github.com/woahitsraj/notproton-audio) by [@woahitsraj](https://github.com/woahitsraj), [ue5-d3dmetal-apple7](https://github.com/MRFOX1230/ue5-d3dmetal-apple7) by [@MRFOX1230](https://github.com/MRFOX1230), [3Shain/dxmt](https://github.com/3Shain/dxmt), [Sikarugir-App/gstreamer](https://github.com/Sikarugir-App/gstreamer), and [Gcenx/DXVK-macOS](https://github.com/Gcenx/DXVK-macOS).

Built with [Google Antigravity](https://antigravity.google) — 100% AI-written code and UI, steered and tested by hand.

## License

[MIT](LICENSE)
