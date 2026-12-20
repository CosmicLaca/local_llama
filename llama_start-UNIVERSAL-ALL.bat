@echo off
setlocal
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "PRESET=%~dp0universal.ini"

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
echo Universal mode: safe global defaults here; model-specific MoE/spec/cache/LoRA
echo overrides are loaded from universal.ini via --models-preset.
echo NOTE: --fit is controlled here (bat) only. Cache quantization is per-model in INI.
echo.

"%SERVER%" --models-dir "%MODELS%" --models-preset "%PRESET%" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port 8080 --fit on --fit-ctx 8192 -ngl 99 -t 8 --parallel 1 --flash-attn on --jinja --no-webui

endlocal
