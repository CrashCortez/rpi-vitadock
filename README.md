# Raspberry Pi PS Vita USB Dock (Video + USB Audio)

A lightweight, plug-and-play Raspberry Pi dock setup for the PS Vita that supports both **UVC USB video** and **UAC USB audio** using `mpv`, `udev`, and `systemd`.

Created by [@CrashCortez](https://github.com/CrashCortez) as a modern low-latency follow-up to [VitaDock-DIY](https://github.com/CrashCortez/VitaDock-DIY).

When you plug your PS Vita into the Raspberry Pi, `mpv` automatically launches fullscreen with low-latency flags and GPU upscaling. When you unplug the Vita, `mpv` exits cleanly.

---

## Features

* **Plug-and-Play Automation:** Uses `udev` and `systemd` to start `mpv` on plug-in and terminate it immediately on disconnect.
* **USB Audio + Video Sync:** Automatically detects the Vita's USB Audio Class device (`vitastream` / `PSVita`) alongside `/dev/video*` with a 20 ms low-latency audio buffer.
* **Hardware-Aware Setup (`setup.sh`):** Detects your Raspberry Pi model, RAM, and connected display mode (Desktop or Console/DRM) to generate `/etc/vitadock.conf`.
* **TV Upscaling Presets:** Interactive setup menu offering **Sharp (`ewa_lanczossharp`)**, **Pixel/Nearest (`nearest`)**, and **Fast (`bilinear`)** scaling filters for 1080p/4K TVs.

---

## Requirements

### PS Vita (Hacked / HENkaku)
Install an audio-enabled UVC streaming kernel plugin under `*KERNEL` in `ur0:tai/config.txt` and reboot your Vita:
* **[VitaStream](https://github.com/devnoname120/vitastream)** (`vitastream.skprx`) *(recommended)*
* Or an audio-enabled fork of `udcd_uvc` (`VitaUSBStream`)

### Raspberry Pi Hardware & OS
* **Recommended:** Raspberry Pi 4, Pi 5, Pi 400, or Pi 500 (Raspberry Pi OS Desktop or Lite)
* **Supported (Lite OS recommended):** Raspberry Pi 3B/3B+/3A+ or Pi Zero 2 W (512 MB RAM models should use **Raspberry Pi OS Lite** to avoid out-of-memory issues)
* **Not Recommended:** Pi 1, Pi 2, or original single-core Pi Zero / Zero W

---

## Installation

1. Clone this repository onto your Raspberry Pi:
   ```bash
   git clone https://github.com/CrashCortez/rpi-vitadock.git
   cd rpi-vitadock
   ```

2. Run the setup script:
   ```bash
   chmod +x setup.sh vitadock.sh uninstall.sh
   sudo ./setup.sh
   ```

3. Choose your preferred video upscaling preset when prompted (or press **Enter** to accept the recommended default for your Pi model):
   * **`1` — Sharp (3D Games):** Uses `ewa_lanczossharp` for crisp 3D edges and UI text (best for Pi 4 / Pi 5).
   * **`2` — Pixel / Nearest:** Uses `nearest` for razor-sharp 2x (1080p) or 4x (4K) integer pixels (best for 2D, PSP, and PS1 games).
   * **`3` — Fast (Low Overhead):** Uses `bilinear` for minimum GPU load (recommended for Pi 3 and Zero 2 W).

4. **Plug in your PS Vita** via USB—video and audio will launch automatically.

---

## Configuration

Settings are stored in `/etc/vitadock.conf`. You can re-run `sudo ./setup.sh` anytime to change presets, or edit `/etc/vitadock.conf` directly:

```bash
PI_TIER="medium-high"
SESSION_MODE="drm"             # "drm" (Lite/Console) or "desktop" (Wayland/X11)
TARGET_UID="1000"
SCALE_FILTER="ewa_lanczossharp"
CSCALE_FILTER="bilinear"
DRM_MODE="1920x1080@60"        # Capped at 1080p60 for zero-lag 2x scaling on 4K TVs
AUDIO_BUFFER="0.02"            # Increase to 0.04 if you hear audio crackling
```

---

## Repository Files

* `setup.sh` — Detects Pi model/display, prompts for scaling preset, writes `/etc/vitadock.conf`, and installs system files.
* `vitadock.sh` — Reads `/etc/vitadock.conf`, detects the Vita's ALSA audio card, and executes `mpv` with low-latency flags.
* `uninstall.sh` — Cleanly removes the `systemd` service, `udev` rule, launcher script, and `/etc/vitadock.conf`.
* `99-vitadock.rules` — `udev` rule matching Sony Vendor ID `054c` (`ATTR{index}=="0"`) to create `/dev/vitavideo` and trigger `systemd`.
* `vitadock.service` — `systemd` unit bound to `/dev/vitavideo` that manages `mpv` startup and shutdown.

---

## Troubleshooting

* **No Audio / Crackling Sound:**
  * Verify your Vita plugin supports USB audio by plugging in the Vita and running `arecord -l` on the Pi. You should see a capture device named `vitastream` or `PSVita`.
  * If audio crackles or pops, edit `/etc/vitadock.conf` and increase `AUDIO_BUFFER="0.02"` to `AUDIO_BUFFER="0.04"`.
* **Video Doesn't Launch on Plug-In:**
  * Check that `/dev/vitavideo` exists when the Vita is connected (`ls -l /dev/vitavideo`).
  * Inspect service logs with:
    ```bash
    journalctl -u vitadock.service -e
    ```
  * Make sure no conflicting Vita USB plugins (such as `udcd_uvc` and `vitastream` enabled at the same time) are active in `ur0:tai/config.txt`.
* **Black Screen on Raspberry Pi OS Desktop:**
  * Ensure your user session is logged into the desktop before plugging in the Vita, or switch to **Raspberry Pi OS Lite** (`SESSION_MODE="drm"`) for dedicated console-style booting.
