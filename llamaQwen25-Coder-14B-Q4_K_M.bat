@echo off
setlocal
cd /d "%~dp0"
set "MODEL=%~dp0models\qwen2.5-coder-14b-instruct-q4_k_m.gguf"
set "SERVER=%~dp0llama\llama-server.exe"
if not exist "%MODEL%" echo ERROR: Model not found: "%MODEL%" ^& exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" ^& exit /b 1
echo Starting Qwen2.5 Coder 14B Q4_K_M on http://127.0.0.1:8080/v1
echo OpenCode model: qwen2.5-coder-14b-q4_k_m
"%SERVER%" --model "%MODEL%" --alias qwen2.5-coder-14b-q4_k_m --host 127.0.0.1 --port 8080 --ctx-size 8192 --n-gpu-layers 99 --jinja --no-webui
endlocal

