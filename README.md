# Comfy Setup

One-command install set of model into an existing ComfyUI install.

## Usage

```bash
# Linux / macOS / Git Bash
./setup-comfyui.sh /path/to/ComfyUI
./setup-comfyui.sh --dry-run /path/to/ComfyUI

# or run it and let it ask for the path
./setup-comfyui.sh

# One-liner
bash <(curl -fsSL https://raw.githubusercontent.com/VeonN4/comfy-setup/refs/heads/main/setup-comfyui.sh)
```

Point it at the folder that contains `main.py`:

| Install type | Path to pass                                   |
| ------------ | ---------------------------------------------- |
| Manual       | the repo root, e.g. `~/ComfyUI`                |
| Desktop app  | the ComfyUI folder you've set as the base path |

## What it installs (~18.5 GB)

| Model                                                              | Destination inside ComfyUI   | Size   |
| ------------------------------------------------------------------ | ---------------------------- | ------ |
| `qwen-image-2.1-step90000-Q8_0.gguf`                               | `models/diffusion_models/`   | 7.2 GB |
| `chatrlabs-omni-turbo-8step-fp32.safetensors`                      | `models/lora/`               | 640 MB |
| `qwen3vl_8b_int8_convrot.safetensors`                              | `models/text_encoders/`      | 8.7 GB |
| `qwen_image_2.1_vae_bf16.safetensors`                              | `models/vae/`                | 644 MB |
| [ComfyUI-GGUF](https://github.com/leejet/ComfyUI-GGUF) custom node | `custom_nodes/ComfyUI-GGUF/` | —      |

It also runs `pip install -r ComfyUI-GGUF/requirements.txt` using the Python that ships with your ComfyUI (`python_embeded`, `.venv` or `venv`, otherwise `python`/`python3` from `PATH`).

The `.gguf` diffusion model needs the **ComfyUI-GGUF** 
