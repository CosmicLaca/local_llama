@echo off
setlocal
cd /d "%~dp0"
set "MODEL=%~dp0models\DeepSeek-R1-Distill-Qwen-14B-Q6_K_L.gguf"
set "SERVER=%~dp0llama\llama-server.exe"
if not exist "%MODEL%" echo ERROR: Model not found: "%MODEL%" & exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" & exit /b 1
echo Starting DeepSeek R1 on http://127.0.0.1:8080/v1
echo OpenCode base URL: http://127.0.0.1:8080/v1
"%SERVER%" --model "%MODEL%" --alias deepseek-r1-distill-qwen-14b --host 127.0.0.1 --port 8080 --ctx-size 8192 --n-gpu-layers 99 --jinja --no-webui
endlocal
