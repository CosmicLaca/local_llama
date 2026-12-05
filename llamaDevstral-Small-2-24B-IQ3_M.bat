@echo off
setlocal
cd /d "%~dp0"
set "MODEL=%~dp0models\devstral-small-2-24b-instruct-2512-iq3_m.gguf"
set "SERVER=%~dp0llama\llama-server.exe"
if not exist "%MODEL%" echo ERROR: Model not found: "%MODEL%" ^& exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" ^& exit /b 1
echo Starting Devstral Small 2 24B IQ3_M on http://127.0.0.1:8080/v1
echo OpenCode model: devstral-small-2-24b-iq3_m
"%SERVER%" --model "%MODEL%" --alias devstral-small-2-24b-iq3_m --host 127.0.0.1 --port 8080 --ctx-size 4096 --n-gpu-layers 99 --jinja --no-webui
endlocal

