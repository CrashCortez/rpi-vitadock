#!/usr/bin/env bash
set -euo pipefail

VIDEO_DEV="/dev/vitavideo"
CONF_FILE="/etc/vitadock.conf"

# Defaults if /etc/vitadock.conf is missing
SESSION_MODE="drm"
TARGET_UID="1000"
SCALE_FILTER="ewa_lanczossharp"
CSCALE_FILTER="bilinear"
DRM_MODE="1920x1080@60"
AUDIO_BUFFER="0.02"

if [[ -r "$CONF_FILE" ]]; then
    # shellcheck source=/dev/null
    source "$CONF_FILE"
fi

# Wait up to 3 seconds for the Vita's USB Audio Class device
AUDIO_CARD=""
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

AUDIO_ARGS=()
if [[ -n "$AUDIO_CARD" ]]; then
    AUDIO_ARGS+=(
        "--audio-file=av://alsa:plughw:CARD=${AUDIO_CARD},DEV=0"
        "--audio-buffer=${AUDIO_BUFFER}"
        "--demuxer-lavf-o=channels=2,sample_rate=48000"
    )
fi

VIDEO_OUT_ARGS=()
if [[ "$SESSION_MODE" == "desktop" ]]; then
    export XDG_RUNTIME_DIR="/run/user/${TARGET_UID}"
    export DISPLAY="${DISPLAY:-:0}"
    VIDEO_OUT_ARGS+=("--vo=gpu,drm,sdl,x11" "--fs")
else
    VIDEO_OUT_ARGS+=("--vo=gpu" "--gpu-context=drm" "--drm-mode=${DRM_MODE}" "--fs")
fi

MPV_BIN=$(command -v mpv || echo "/usr/bin/mpv")

exec "${MPV_BIN}" "av://v4l2:${VIDEO_DEV}" \
    --profile=low-latency \
    --untimed \
    --no-cache \
    --no-osc \
    --no-input-default-bindings \
    --video-sync=audio \
    --framedrop=vo \
    --keepaspect=yes \
    --scale="${SCALE_FILTER}" \
    --cscale="${CSCALE_FILTER}" \
    "${VIDEO_OUT_ARGS[@]}" \
    "${AUDIO_ARGS[@]}"
