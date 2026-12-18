#!/usr/bin/env bash
set -euo pipefail

VIDEO_DEV="/dev/vitavideo"
AUDIO_CARD=""

# Wait up to 3 seconds for the Vita's USB Audio Class device to appear
for _ in {1..30}; do
    if grep -qi "vitastream" /proc/asound/cards 2>/dev/null; then
        AUDIO_CARD="vitastream"
        break
    elif grep -qi "PSVita" /proc/asound/cards 2>/dev/null; then
        AUDIO_CARD="PSVita"
        break
    fi
    sleep 0.1
done

# Build audio flag if USB audio plugin is active
AUDIO_ARGS=()
if [[ -n "$AUDIO_CARD" ]]; then
    AUDIO_ARGS+=(
        "--audio-file=av://alsa:plughw:CARD=${AUDIO_CARD},DEV=0"
        "--audio-buffer=0.02"
        "--demuxer-lavf-o=channels=2,sample_rate=48000"
    )
fi

# Detect Desktop (Wayland/X11) vs. Raspberry Pi OS Lite (DRM/KMS console)
VIDEO_OUT_ARGS=()
if [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then
    VIDEO_OUT_ARGS+=("--fs")
else
    VIDEO_OUT_ARGS+=("--vo=gpu" "--gpu-context=drm" "--fs")
fi

# exec replaces the shell so systemd tracks mpv's PID directly for clean exits
exec /usr/bin/mpv "av://v4l2:${VIDEO_DEV}" \
    --profile=low-latency \
    --untimed \
    --no-cache \
    --no-osc \
    --no-input-default-bindings \
    --video-sync=audio \
    --framedrop=vo \
    "${VIDEO_OUT_ARGS[@]}" \
    "${AUDIO_ARGS[@]}"
