# Raspberry Pi PS Vitadock MPV (Video + USB Audio)

A lightweight, plug-and-play Raspberry Pi dock setup for the PS Vita that supports both **UVC USB video** and **UAC USB audio** using `mpv`, `udev`, and `systemd`—building on [VitaDock-DIY](https://github.com/CrashCortez/VitaDock-DIY) with native USB audio support and automatic hardware detection.

When you plug your PS Vita into the Raspberry Pi, `mpv` automatically installs/updates during setup and launches fullscreen with low-latency flags and GPU upscaling whenever docked. When you unplug the Vita, `mpv` exits cleanly.

---

## Features

* **Plug-and-Play Automation:** Uses `udev` and `systemd` to start `mpv` on plug-in and terminate it immediately on disconnect.
* **USB Audio + Video Sync:** Automatically detects the Vita's USB Audio Class device (`vitastream` / `PSVita`) alongside `/dev/video*` with a configurable low-latency audio buffer (default `20 ms`).
* **Two Setup Options (`setup1.sh` & `setup.sh`):** Choose between a RetroPie-style interactive TUI menu wizard (`setup1.sh`) with built-in live diagnostics and uninstaller, or a quick command-line installer (`setup.sh`).
* **TV Upscaling Presets:** Supports **Sharp (`ewa_lanczossharp`)**, **Pixel/Nearest (`nearest`)**, and **Fast (`bilinear`)** scaling filters for 1080p/4K TVs.

---

## Requirements

### PS Vita (Hacked / HENkaku)
Install an audio-enabled UVC streaming kernel plugin under `*KERNEL` in `ur0:tai/config.txt` and reboot your Vita:
* **[VitaStream](https://github.com/devnoname120/vitastream)** (`vitastream.skprx`) *(recommended)*
* Or an audio-enabled fork of `udcd_uvc` (`VitaUSBStream`)
  * *Tip:* Use `vitastream_lcd_off.skprx` (Slim) or `vitastream_oled_off.skprx` (Original) to turn off the Vita's screen while docked, saving battery and preventing OLED burn-in.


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
   chmod +x setup.sh setup1.sh vitadock.sh uninstall.sh
   ```

2. Choose **either** setup script to install/update `mpv` and configure your Pi:

   * **Option A — Interactive Setup Wizard (RetroPie-style menu):**
     ```bash
     sudo ./setup1.sh
     ```
     *Includes menus for Quick Install, Upscaling Presets, Audio Buffer (`20ms` / `40ms` / `60ms`), Display Mode (`drm` / `desktop`), Live Diagnostics, and Uninstall.*

   * **Option B — Quick CLI Installer:**
     ```bash
     sudo ./setup.sh
     ```
     *Prompts for your upscaling preset (or press **Enter** to accept the auto-detected default for your Pi model).*

3. **Plug in your PS Vita** via USB—video and audio will launch automatically.

---

## Configuration

Settings are stored in `/etc/vitadock.conf`. You can re-run `sudo ./setup1.sh` or `sudo ./setup.sh` anytime to change settings, or edit `/etc/vitadock.conf` directly:

```bash
PI_TIER="medium-high"
SESSION_MODE="drm"             # "drm" (Lite/Console) or "desktop" (Wayland/X11)
TARGET_UID="1000"
SCALE_FILTER="ewa_lanczossharp"
CSCALE_FILTER="bilinear"
DRM_MODE="1920x1080@60"        # Capped at 1080p60 for zero-lag 2x scaling on 4K TVs
AUDIO_BUFFER="0.02"            # Increase to 0.04 if you hear audio crackling
```
## Optional Hardware Tuning (USB Power & GPU/CPU Memory)

Neither `setup1.sh` nor `setup.sh` alters your Raspberry Pi's boot configuration unless you explicitly opt in. Both scripts automatically back up your active boot file (`/boot/firmware/config.txt` or `/boot/config.txt`) with a `.vitadock.bak` extension before making changes, and require a **reboot** to take effect.

* **In `setup1.sh` (Wizard):** Select **Option 4 — Power & CPU/GPU Memory Tuning (Optional)**.
* **In `setup.sh` (CLI):** Answer the optional prompt during installation (defaults to **No / Skip**).

### Available Options
* **Pi 5 High-Current USB (`usb_max_current_enable=1`):** Raises total USB port output from `600 mA` to `1.6 A` so the PS Vita charges faster while docked.
  > **Warning:** Only enable this on a **Raspberry Pi 5** powered by the **official 27W (5.1V/5A) USB-C power supply**. Using a weaker power supply with `1.6 A` USB output enabled can cause undervoltage warnings and CPU/GPU throttling.
* **GPU / CPU Memory Split (`gpu_mem`):**
  * **`128 MB` (`gpu_mem=128`):** Balanced split for 512 MB / 1 GB boards (**Pi Zero 2 W**, **Pi 3B/3B+**) so `mpv` has enough video memory without starving the OS.
  * **`256 MB` (`gpu_mem=256`):** Extra video memory for **Pi 4 / Pi 400** (2 GB+ RAM) when running sharp upscaling shaders.
  * *(Not needed on **Pi 5**, which allocates GPU memory dynamically).*
* **Reset to OS Defaults:** Removes both lines from `config.txt` and restores standard Raspberry Pi OS behavior.

---

## Repository Files

* `setup1.sh` — RetroPie-style `whiptail` setup wizard with live diagnostics, audio/display tuning, and uninstaller.
* `setup.sh` — Lightweight CLI installer that detects Pi hardware/display, installs/updates `mpv`, and generates `/etc/vitadock.conf`.
* `vitadock.sh` — Reads `/etc/vitadock.conf`, detects the Vita's ALSA audio card, and executes `mpv` with low-latency flags.
* `99-vitadock.rules` — `udev` rule matching Sony Vendor ID `054c` (`ATTR{index}=="0"`) to create `/dev/vitavideo` and trigger `systemd`.
* `vitadock.service` — `systemd` unit bound to `/dev/vitavideo` that manages `mpv` startup and shutdown.
* `uninstall.sh` — Standalone CLI uninstaller to remove all installed rules, services, scripts, and configs.

---

## Troubleshooting

* **Live Diagnostics (Wizard):**
  * Run `sudo ./setup1.sh` and select **Option 4 (View Live Diagnostics)** while your Vita is plugged in to verify `/dev/vitavideo`, ALSA audio detection, `systemd` service status, and `mpv` version.
* **No Audio / Crackling Sound:**
  * Verify your Vita plugin supports USB audio by plugging in the Vita and running `arecord -l` on the Pi. You should see a capture device named `vitastream` or `PSVita`.
  * If audio crackles or pops, select `40 ms` (`0.04`) in `setup1.sh` or edit `AUDIO_BUFFER="0.04"` in `/etc/vitadock.conf`.
* **Video Doesn't Launch on Plug-In:**
  * Check that `/dev/vitavideo` exists when the Vita is connected (`ls -l /dev/vitavideo`).
  * Inspect service logs with:
    ```bash
    journalctl -u vitadock.service -e
    ```
  * Make sure no conflicting Vita USB plugins (such as `udcd_uvc` and `vitastream` enabled at the same time) are active in `ur0:tai/config.txt`.
* **Black Screen on Raspberry Pi OS Desktop:**
  * Ensure your user session is logged into the desktop before plugging in the Vita, or switch to **Raspberry Pi OS Lite** (`SESSION_MODE="drm"`) for dedicated console-style booting.

---

## Uninstalling

Run `sudo ./setup1.sh` and select **Option 5 (Uninstall VitaDock)**, or run the standalone script:
```bash
sudo ./uninstall.sh
```
## Credits

- [xerpi](https://github.com/xerpi) for [vita-udcd-uvc](https://github.com/xerpi/vita-udcd-uvc), the original plugin that made the Vita a USB webcam. vitastream and everything else here is built on it.
- [SilentNightx](https://github.com/SilentNightx) and the original VitaDock team (Bu, ZoidBerg, Si, David-OX and myself Crash) for [VitaDock+](https://github.com/SilentNightx/VitaDockPlus) and the original VitaDock.
- [devnoname120](https://github.com/devnoname120) for [vitastream](https://github.com/devnoname120/vitastream), which the dock uses for picture and sound.
- [BMK-Studio](https://github.com/BMK-Studio) for [VitaUSBStream](https://github.com/BMK-Studio/VitaUSBStream), another take on picture and sound over USB that helped show what was possible.
- [TheOfficialFloW](https://github.com/TheOfficialFloW), Team Molecule and everyone behind HENkaku, and [Yifan Lu](https://github.com/yifanlu) for [taiHEN](https://github.com/yifanlu/taiHEN), which vitadock_psfix uses to do its thing.
- The [VitaSDK](https://vitasdk.org) team for the toolchain and the [vita-headers](https://github.com/vitasdk/vita-headers) docs.
- [GStreamer](https://gstreamer.freedesktop.org/), [mpv](https://mpv.io/), [pygame](https://www.pygame.org/), [Plymouth](https://www.freedesktop.org/wiki/Software/Plymouth/) and [bluez-alsa](https://github.com/arkq/bluez-alsa), which do the heavy lifting on the Pi.
