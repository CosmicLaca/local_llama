# Llama.cpp Local Launcher & Preset Setup (Windows)

A small Windows-focused setup for running **llama.cpp `llama-server.exe`** in **router mode** with reusable `.bat` launchers and per-model `.ini` preset files.

This repository is built around a practical local workflow:
- keep many GGUF models in one `models/` directory,
- start `llama-server` with safe global defaults,
- store per-model options (LoRA, mmproj, MoE cache, speculative draft, KV cache quantization, etc.) in preset `.ini` files,
- quickly switch presets at startup.

> **Note:** Real/private preset files may contain local paths and personal model names. Use the included `*.example.ini` templates for public/shared configurations.

---

## Features

### Universal launcher (`llama_start-UNIVERSAL-ALL.bat`)
The universal launcher starts `llama-server.exe` in router mode and lets you choose runtime options interactively:

- **`--fit` mode**: `on` / `off` (default: `on`)
- **`--fit-ctx` minimum**: default `8192` (maximum/context fitting is managed by `--fit`)
- **`--port`**: default `8080`
- **Preset INI selection**:
  - lists available `*.ini` files in the launcher folder
  - includes `None` option (start without `--models-preset`, BAT presets only)
  - if no `*.ini` files are found, it starts without error (BAT presets only)

### MoE override prompts (only when relevant)
When a selected INI contains MoE-related keys, the launcher can detect them and prompt for overrides:

- **`cpu-moe`**: `Default` (keep INI values), `true`, or `false`
- **`moe-cache-mib`**: `Default` (keep INI values) or custom integer (MiB)
- **`moe-cache-cpu-share`**: `Default` (keep INI values) or custom float (e.g. `0.9`)

If the selected INI does **not** contain those keys, the prompts are skipped automatically.

### KV cache type override prompt (only when relevant)
When a selected INI contains `cache-type-k` and/or `cache-type-v`, the launcher can prompt for one value to apply to both keys:

- **`Default`**: keep INI values
- **`q4_0`**: use `q4_0` for all `cache-type-k` and `cache-type-v` values
- **`q8_0`**: use `q8_0` for all `cache-type-k` and `cache-type-v` values
- **`f16`**: use `f16` for all `cache-type-k` and `cache-type-v` values

If the selected INI does **not** contain those keys, the prompt is skipped automatically.

### Safe temp-preset patching
When you override MoE or KV cache type values:
- the selected INI is copied to a temp file (`%TEMP%\llama_universal_preset.ini`) via `cmd.exe`
- only the selected key(s) are patched (via PowerShell)
- the **original INI is not modified**
- if patching fails, the launcher falls back to the original INI

---

## Repository Contents

### Launchers
- `llama_start-UNIVERSAL-ALL.bat` — recommended interactive universal launcher
- Other `llama_start-*.bat` files — legacy/specialized launcher variants (MoE/MCP/Vision/Lora/MTP/FIT-off combinations)

### Preset INI files (local/private)
- `universal.ini` — mixed MoE + dense + LoRA + mmproj + speculative examples (local setup)
- `setup.ini` — local preset file (LoRA/mmproj focused)
- `setup_mtp.ini` — local preset file with speculative decoding entries
- `setup_lora_moe_media.ini` — local preset file (LoRA + mmproj, MoE settings included)
- `setup_lora_media.ini` — local preset file (LoRA + mmproj, no MoE-specific settings)
- `setup_media.ini` — local preset file (mmproj/media only)

### Example templates (safe to publish)
- `universal.example.ini`
- `setup.example.ini`
- `setup_mtp.example.ini`
- `setup_lora_moe_media.example.ini`
- `setup_lora_media.example.ini`
- `setup_media.example.ini`

These templates use placeholder model IDs and paths.

---

## Requirements

- **Windows** (batch launcher is `.bat`)
- **llama.cpp** build with `llama-server.exe`
- GGUF model files in a local `models/` directory
- (Optional) `mmproj` GGUF files for vision/media models
- (Optional) LoRA GGUF files
- (Optional) speculative draft/MTP/dflash model files
- **PowerShell** (recommended) for INI override patching (`moe-cache-mib`, `moe-cache-cpu-share`, `cpu-moe`, `cache-type-k`, `cache-type-v`)

> The launcher itself runs in `cmd.exe`. PowerShell is only used for optional temp-INI text patching.

---

## Quick Start

1. Place `llama-server.exe` in `.\llama\llama-server.exe` (or adjust the BAT path).
2. Put your GGUF models in `.\models\`.
3. (Optional) Create a preset INI from one of the `*.example.ini` templates.
4. Run:

```bat
llama_start-UNIVERSAL-ALL.bat
```

5. Choose startup options when prompted:
   - fit mode (`on`/`off`)
   - fit-context minimum
   - port
   - preset INI (`None` or one of the detected `*.ini` files)
   - MoE overrides (only if the selected INI contains MoE keys)

The server starts in router mode (default URL): `http://127.0.0.1:8080/v1` (unless you change the port).

---

## Folder/Layout Expectations

Typical layout:

```text
.
├─ llama\
│  └─ llama-server.exe
├─ models\
│  ├─ SomeModel.gguf
│  └─ ...
├─ loras\                 (optional)
├─ mmproj\                (optional)
├─ mtp\                   (optional, speculative draft models)
├─ llama_start-UNIVERSAL-ALL.bat
├─ universal.ini          (local/private)
└─ universal.example.ini  (template)
```

### Vision/mmproj models
If a model needs an mmproj file, follow your llama.cpp router/model layout conventions. A common pattern is placing the model and its `mmproj*.gguf` together in a subfolder (as noted in the launcher output).

---

## Preset INI Format (llama.cpp `--models-preset`)

The INI file is passed to `llama-server` via `--models-preset`.

- Each section name should match the **model ID** shown by `/v1/models` (commonly the GGUF filename without `.gguf`).
- Keys correspond to llama-server model options (for example `mmproj`, `lora`, `model-draft`, `spec-type`, `cpu-moe`, `moe-cache-mib`, etc.).
- Use only options supported by your llama.cpp build.

### Example: MoE model (LoRA + mmproj + speculative draft)

```ini
[Example-MoE-Model-Q4_K_M]
cpu-moe = true
moe-cache-mib = 2048
moe-cache-cpu-share = 0.9
lazy-mode = on
cache-type-k = q4_0
cache-type-v = q4_0
lora = C:\path\to\loras\example-lora-1.gguf,C:\path\to\loras\example-lora-2.gguf
mmproj = C:\path\to\mmproj\example-model.mmproj.gguf
model-draft = C:\path\to\mtp\example-draft-model.gguf
spec-type = draft-mtp
spec-draft-n-max = 2
spec-draft-p-min = 0.75
```

### Example: Dense model (no MoE cache options)

```ini
[Example-Dense-Vision-Model-Q8_0]
cache-type-k = q8_0
cache-type-v = q8_0
mmproj = C:\path\to\mmproj\example-dense-mmproj.gguf
```

---

## Universal Launcher: What Is Global vs Per-Model

### Global (BAT-controlled)
The universal launcher intentionally keeps some settings global, including:
- router/model loading flags (`--models-dir`, `--models-max 1`, `--models-autoload`, `--mmproj-auto`)
- network (`--host`, `--port`)
- fit controls (`--fit`, `--fit-ctx`)
- common runtime defaults (`-ngl 99`, `-t 8`, `--parallel 1`, `--flash-attn on`, `--jinja`, `--no-webui`)

### Per-model (INI-controlled)
Model-specific options are stored in the selected preset INI, for example:
- `cpu-moe`, `moe-cache-mib`, `moe-cache-cpu-share` (MoE-only)
- `cache-type-k`, `cache-type-v`
- `lora`
- `mmproj`
- `model-draft`, `spec-type`, `spec-draft-*`

This separation helps avoid loading MoE-only options globally for non-MoE models.

---

## Notes & Tips

- **Do not set `--fit on/off` in the INI** in this setup (the BAT controls it).
- **MoE cache options are MoE-only**. Applying them to non-MoE models may cause load issues.
- **KV cache quantization (`cache-type-k/v`)** is a VRAM/quality tradeoff and depends on your llama.cpp build’s supported values.
- **Speculative decoding** settings must match a compatible draft model/type for the target model.
- If you publish your config, prefer `*.example.ini` templates with placeholder IDs/paths.

---

## Troubleshooting

- **`llama-server.exe` not found**: verify `.\llama\llama-server.exe` exists or update the BAT.
- **No models found**: verify `.\models\` path and GGUF filenames.
- **INI not applied**: confirm the section name matches the model ID shown by `/v1/models`.
- **MoE model fails with MoE cache options**: only use `cpu-moe` / `moe-cache-*` on MoE models.
- **Patch prompt fails**: PowerShell may be unavailable; launcher falls back to original INI.

---

## Disclaimer

This repository contains local launcher scripts and configuration templates for experimentation. Model files, LoRAs, mmproj files, and draft models are not included. Always verify flags/options against your installed `llama.cpp` version.
