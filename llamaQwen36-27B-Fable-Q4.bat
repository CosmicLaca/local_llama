@echo off
setlocal
cd /d "%~dp0"
set "MODEL=%~dp0models\Qwen3.6-27B-Fable-Fus-711-UnHeretic-NM-DAU-NEO-MAX-NEO-LOW-MTP-IQ4_XS.gguf"
set "SERVER=%~dp0llama\llama-server.exe"
if not exist "%MODEL%" echo ERROR: Model not found: "%MODEL%" & exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" & exit /b 1
echo Starting Qwen 3.6 27B Fable IQ4_XS on http://127.0.0.1:8080/v1
echo OpenCode model: qwen3.6-27b-fable-iq4_xs
"%SERVER%" --model "%MODEL%" --alias qwen3.6-27b-fable-iq4_xs --host 127.0.0.1 --port 8080 --ctx-size 4096 --n-gpu-layers 99 --jinja --no-webui
endlocal
