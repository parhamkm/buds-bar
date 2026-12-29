<div align="center">

<img src="assets/demo-v2.gif" alt="Buds Bar Widget & Push to Hear Demo" width="100%" />

# Buds Bar

**Native Samsung Galaxy Buds controller for the macOS menu bar.**

[![CI](https://github.com/parhamkm/buds-bar/actions/workflows/ci.yml/badge.svg)](https://github.com/parhamkm/buds-bar/actions/workflows/ci.yml)
[![macOS](https://img.shields.io/badge/macOS-13%2B-0A0A0C?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-3B82F6?style=flat-square)](LICENSE)
[![Zero Network](https://img.shields.io/badge/Privacy-100%25%20Local-2EA44F?style=flat-square)](#privacy)

[Features](#features) · [Build & Run](#build--run) · [فارسی](README.fa.md)

</div>

---

## Push to Hear (Talking Mode)

Have a quick conversation without taking your earbuds out or fumbling with the volume slider:

| Gesture | Action |
| :--- | :--- |
| **Hold `Right ⌥`** *(>120ms)* | Switches Buds to **Ambient** + ducks Mac volume to **18%** (or **Mutes**) with a floating HUD pill. Release to restore ANC & volume. |
| **Triple-tap `Right ⌥`** | **Locks** Talking Mode ON hands-free (ducked to 18%). |
| **Single-tap `⌥`** *(while locked)* | Unlocks and restores your exact previous noise control mode & volume. |

## Features

- **Noise Control:** Instant switching between **Off**, **ANC**, and **Ambient**.
- **ANC Strength:** Toggle **Low** or **High** noise cancellation.
- **Equalizer Presets:** `Normal`, `Bass`, `Soft`, `Dynamic`, `Clear`, `Treble`.
- **Smart Toggles:** **Voice Detect** and **Lock Touchpad**.
- **Quick Modes:** One-tap **Focus**, **Cinema**, and **Night** presets.
- **Auto-Discovery:** Finds any paired Galaxy Buds device automatically — no hardcoded MAC addresses or setup files.
- **Pure Native & Lightweight:** Built with `Swift`, `SwiftUI`, and `IOBluetooth` directly over Bluetooth SPP/RFCOMM. Zero external dependencies.

## Build & Run

```bash
git clone https://github.com/parhamkm/buds-bar.git
cd buds-bar
chmod +x build.sh
./build.sh
open "build/Buds Bar.app"
```

Pair your Galaxy Buds in **System Settings → Bluetooth** and click the earbuds icon in the menu bar.

## Privacy

- **100% Local:** Communicates strictly over Bluetooth SPP/RFCOMM with your paired earbuds.
- **Zero Network Calls:** No analytics, no telemetry, no accounts, and no cloud services.

## License

MIT — see [LICENSE](LICENSE).
