#!/usr/bin/env bash
#
# setup-comfyui.sh - download the Qwen-Image 2.1 model set into ComfyUI.
#
# Usage:
#   ./setup-comfyui.sh /path/to/ComfyUI
#   COMFYUI_PATH=/path/to/ComfyUI ./setup-comfyui.sh
#   ./setup-comfyui.sh                  # asks for the path
#   ./setup-comfyui.sh --dry-run /path/to/ComfyUI   # show the plan only
#
# Safe to re-run: finished files are skipped and partial downloads resume.
#
set -euo pipefail

# ---------------------------------------------------------------------------
# What gets installed: "destination|file name|url|size"
# SETUP.md links use /blob/main/ which returns an HTML page, so the URLs
# below use /resolve/main/ (or a pinned commit) to get the real file.
# ---------------------------------------------------------------------------
MANIFEST=(
  "models/diffusion_models|qwen-image-2.1-step90000-Q8_0.gguf|https://huggingface.co/chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized/resolve/main/qwen-image-2.1-step90000-Q8_0.gguf|7.2 GB"
  "models/lora|chatrlabs-omni-turbo-8step-fp32.safetensors|https://huggingface.co/chatrlabs/Qwen-Image-2.1-Uncensored-Omni-LoRA-v0.1/resolve/main/chatrlabs-omni-turbo-8step-fp32.safetensors|640 MB"
  "models/text_encoders|qwen3vl_8b_int8_convrot.safetensors|https://huggingface.co/Comfy-Org/Qwen-Image-2.1/resolve/aacf31a6d48e707f352ecba714cee0680da3479b/text_encoders/qwen3vl_8b_int8_convrot.safetensors|8.7 GB"
  "models/vae|qwen_image_2.1_vae_bf16.safetensors|https://huggingface.co/Comfy-Org/Qwen-Image-2.1/resolve/aacf31a6d48e707f352ecba714cee0680da3479b/vae/qwen_image_2.1_vae_bf16.safetensors|644 MB"
)

GGUF_REPO="https://github.com/leejet/ComfyUI-GGUF.git"
GGUF_DIR_NAME="ComfyUI-GGUF"

DRY_RUN=0

if [[ -t 1 ]]; then
  C_STEP=$'\033[1;34m'; C_OK=$'\033[1;32m'; C_WARN=$'\033[1;33m'; C_ERR=$'\033[1;31m'; C_OFF=$'\033[0m'
else
  C_STEP=""; C_OK=""; C_WARN=""; C_ERR=""; C_OFF=""
fi

step() { printf '%s==>%s %s\n' "$C_STEP" "$C_OFF" "$*"; }
ok()   { printf '%s  ok%s %s\n' "$C_OK" "$C_OFF" "$*"; }
warn() { printf '%s  !!%s %s\n' "$C_WARN" "$C_OFF" "$*" >&2; }
die()  { printf '%s xxx%s %s\n' "$C_ERR" "$C_OFF" "$*" >&2; exit 1; }
usage() { awk 'NR>2 && /^#/ { sub(/^# ?/, ""); print; next } NR>2 { exit }' "${BASH_SOURCE[0]}"; }

# expand ~, make absolute, drop trailing slashes
resolve_path() {
  local p="${1/#\~/$HOME}"
  [[ $p != /* ]] && p="$PWD/$p"
  while [[ $p == */ && $p != / ]]; do p="${p%/}"; done
  printf '%s' "$p"
}

human_size() { du -h "$1" 2>/dev/null | cut -f1 || printf '?'; }

find_python() {
  local parent candidates c
  parent="$(dirname "$COMFYUI_PATH")"
  candidates=(
    "$COMFYUI_PATH/python_embeded/python.exe"   # Windows portable layout
    "$parent/python_embeded/python.exe"
    "$COMFYUI_PATH/.venv/bin/python"
    "$COMFYUI_PATH/.venv/Scripts/python.exe"
    "$COMFYUI_PATH/venv/bin/python"
    "$COMFYUI_PATH/venv/Scripts/python.exe"
  )
  for c in "${candidates[@]}"; do
    [[ -x $c ]] && { printf '%s' "$c"; return 0; }
  done
  command -v python3 2>/dev/null || command -v python 2>/dev/null || return 1
}

download() {
  local url=$1 out=$2 name=$3 size=$4
  if [[ -s $out ]]; then
    ok "skip $name (already there, $(human_size "$out"))"
    return 0
  fi
  step "fetch $name (~$size)"
  if (( DRY_RUN )); then
    printf '  would: curl -L --fail -C - -o %s\n' "$out"
    printf '         %s\n' "$url"
    return 0
  fi
  mkdir -p "$(dirname "$out")"
  if curl -L --fail --retry 3 --retry-delay 3 --connect-timeout 20 \
       -C - --progress-bar -o "$out" "$url"; then
    ok "done $name ($(human_size "$out"))"
    return 0
  fi
  warn "resume failed for $name, restarting from scratch"
  rm -f "$out"
  curl -L --fail --retry 3 --retry-delay 3 --connect-timeout 20 \
    --progress-bar -o "$out" "$url"
  ok "done $name ($(human_size "$out"))"
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  --dry-run) DRY_RUN=1; shift ;;
esac

# ---------------------------------------------------------------------------
# 1. Where is ComfyUI?
# ---------------------------------------------------------------------------
COMFYUI_PATH="${1:-${COMFYUI_PATH:-}}"
if [[ -z $COMFYUI_PATH ]]; then
  printf 'Path to your ComfyUI install (folder that contains main.py): '
  read -r COMFYUI_PATH || true
fi
[[ -n ${COMFYUI_PATH:-} ]] || die "no ComfyUI path given"
COMFYUI_PATH="$(resolve_path "$COMFYUI_PATH")"
[[ -d $COMFYUI_PATH ]] || die "not a directory: $COMFYUI_PATH"

if [[ ! -f $COMFYUI_PATH/main.py && ! -d $COMFYUI_PATH/comfy ]]; then
  warn "$COMFYUI_PATH does not look like ComfyUI (no main.py or comfy/ found)"
  printf 'Continue anyway? [y/N] '
  read -r ans || true
  [[ ${ans:-} =~ ^[Yy]$ ]] || die "aborted"
fi

for tool in curl git; do
  command -v "$tool" >/dev/null || die "required tool not found: $tool"
done

step "ComfyUI: $COMFYUI_PATH"
avail_kb="$(df -Pk "$COMFYUI_PATH" 2>/dev/null | awk 'NR==2 {print $4}')" || true
if [[ -n ${avail_kb:-} ]] && (( avail_kb < 25 * 1024 * 1024 )); then
  warn "less than 25 GB free on that drive; the download needs ~18.5 GB"
fi

# ---------------------------------------------------------------------------
# 2. Models
# ---------------------------------------------------------------------------
for entry in "${MANIFEST[@]}"; do
  IFS='|' read -r rel name url size <<< "$entry"
  download "$url" "$COMFYUI_PATH/$rel/$name" "$name" "$size"
done

# ---------------------------------------------------------------------------
# 3. ComfyUI-GGUF custom node (needed to load the .gguf diffusion model)
# ---------------------------------------------------------------------------
EXT_DIR="$COMFYUI_PATH/custom_nodes/$GGUF_DIR_NAME"
if (( DRY_RUN )); then
  if [[ -d $EXT_DIR/.git ]]; then
    step "would update $GGUF_DIR_NAME"
    printf '  would: git -C %s pull --ff-only\n' "$EXT_DIR"
  else
    step "would clone $GGUF_DIR_NAME"
    printf '  would: git clone --depth 1 %s %s\n' "$GGUF_REPO" "$EXT_DIR"
  fi
elif [[ -d $EXT_DIR/.git ]]; then
  step "update $GGUF_DIR_NAME"
  git -C "$EXT_DIR" pull --ff-only
elif [[ -d $EXT_DIR ]]; then
  warn "$EXT_DIR exists but is not a git checkout, leaving it untouched"
else
  step "clone $GGUF_DIR_NAME"
  mkdir -p "$COMFYUI_PATH/custom_nodes"
  git clone --depth 1 "$GGUF_REPO" "$EXT_DIR"
fi

REQ="$EXT_DIR/requirements.txt"
if (( DRY_RUN )); then
  step "would install $GGUF_DIR_NAME/requirements.txt with the ComfyUI python"
elif [[ -f $REQ ]]; then
  PY="$(find_python || true)"
  if [[ -n $PY ]]; then
    step "pip install -r $REQ"
    if ! "$PY" -m pip install -r "$REQ"; then
      warn "retrying with --no-build-isolation"
      "$PY" -m pip install --no-build-isolation -r "$REQ"
    fi
  else
    warn "no python found next to ComfyUI; install manually:"
    warn "<comfyui-python> -m pip install -r \"$REQ\""
  fi
else
  warn "no requirements.txt in $EXT_DIR, skipping pip install"
fi

# ---------------------------------------------------------------------------
# 4. Done
# ---------------------------------------------------------------------------
if (( DRY_RUN )); then
  step "dry run complete - nothing was downloaded"
  exit 0
fi

step "finished - files in place:"
for entry in "${MANIFEST[@]}"; do
  IFS='|' read -r rel name url size <<< "$entry"
  if [[ -s $COMFYUI_PATH/$rel/$name ]]; then
    ok "$rel/$name ($(human_size "$COMFYUI_PATH/$rel/$name"))"
  else
    warn "$rel/$name is missing"
  fi
done
printf 'Restart ComfyUI, then pick these in the loaders:\n'
printf '  diffusion model : qwen-image-2.1-step90000-Q8_0.gguf  (Unet Loader (GGUF))\n'
printf '  lora            : chatrlabs-omni-turbo-8step-fp32.safetensors\n'
printf '  text encoder    : qwen3vl_8b_int8_convrot.safetensors\n'
printf '  vae             : qwen_image_2.1_vae_bf16.safetensors\n'
