@echo off
setlocal
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"

if not exist "%MODELS%" echo ERROR: Model directory not found: "%MODELS%" & exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" & exit /b 1

echo Starting llama.cpp router on http://127.0.0.1:8080/v1
echo All GGUF files in "%MODELS%" will be exposed through /v1/models.
echo Router mode loads at most one selected model at a time to preserve VRAM.
"%SERVER%" --models-dir "%MODELS%" --models-max 1 --models-autoload --host 127.0.0.1 --port 8080 --ctx-size 32768 --n-gpu-layers 99 --n-cpu-moe 25 --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0 --jinja --no-webui

endlocal