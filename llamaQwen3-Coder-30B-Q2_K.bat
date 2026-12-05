@echo off
setlocal
cd /d "%~dp0"
set "MODEL=%~dp0models\Qwen3-Coder-30B-A3B-Instruct-Q2_K.gguf"
set "SERVER=%~dp0llama\llama-server.exe"
if not exist "%MODEL%" echo ERROR: Model not found: "%MODEL%" ^& exit /b 1
if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" ^& exit /b 1
echo Starting Qwen3 Coder 30B A3B Q2_K on http://127.0.0.1:8080/v1
echo OpenCode model: qwen3-coder-30b-a3b-q2_k
"%SERVER%" --model "%MODEL%" --alias qwen3-coder-30b-a3b-q2_k --host 127.0.0.1 --port 8080 --ctx-size 4096 --n-gpu-layers 99 --jinja --no-webui
endlocal

