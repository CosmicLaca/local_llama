@echo off
setlocal
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "PRESET=%~dp0setup_mtp.ini"

if not exist "%MODELS%" (
    echo ERROR: Model directory not found: "%MODELS%"
    pause
    exit /b 1
)

if not exist "%SERVER%" (
    echo ERROR: llama-server.exe not found: "%SERVER%"
    pause
    exit /b 1
)

if not exist "%PRESET%" (
    echo ERROR: Preset INI not found: "%PRESET%"
    pause
    exit /b 1
)

echo.
echo Starting llama.cpp router on http://127.0.0.1:8080/v1
echo Models directory: "%MODELS%"
echo Preset INI: "%PRESET%"
echo.
echo Normal GGUF models can stay directly in the models folder.
echo Vision models must be placed in their own subfolder together
echo with an mmproj GGUF file whose name starts with "mmproj".
echo Example:
echo   models\Qwen-VL\Qwen-VL.gguf
echo   models\Qwen-VL\mmproj-Qwen-VL-f16.gguf
echo.
echo Router mode loads at most one selected model at a time.
echo MoE optimization: all MoE expert weights offloaded to CPU RAM to free VRAM for context.
echo Per-model LoRA/preset overrides are loaded from setup.ini.
echo.

"%SERVER%" --models-dir "%MODELS%" --models-preset "%PRESET%" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port 8080 -cmoe -ngl 99 --fit off --fit-ctx 8192 --moe-cache-mib 2048 --moe-cache-cpu-share 0.9 -t 8 --parallel 1 --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0 --jinja --no-webui

endlocal
