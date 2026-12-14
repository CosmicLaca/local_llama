@echo off
setlocal
cd /d "%~dp0"

set "SERVER=%~dp0llama\llama-server.exe"
set "MODEL=%~dp0models\Qwen4-35B-A3B-IT-UC-Q4\Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf"
set "MTP=%~dp0models\Qwen4-35B-A3B-IT-UC-Q4\mtp-Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf"
set "MMPROJ=%~dp0models\Qwen4-35B-A3B-IT-UC-Q4\mmproj-Qwen4-35B-A3B-Uncensored-BF16.gguf"
set "LORAS=%~dp0loras\Qwen4-35B\Qwen4-35B-A3B-AntiSlop.gguf,%~dp0loras\Qwen4-35B\qwen4-35b-a3b-multilingual-fix.gguf,%~dp0loras\Qwen4-35B\Qwen4-35B-A3B-Pi-Agent-v2-LoRA-F16.gguf"

if not exist "%SERVER%" echo ERROR: llama-server.exe not found: "%SERVER%" & pause & exit /b 1
if not exist "%MODEL%" echo ERROR: Main model not found: "%MODEL%" & pause & exit /b 1
if not exist "%MTP%" echo ERROR: MTP model not found: "%MTP%" & pause & exit /b 1
if not exist "%MMPROJ%" echo ERROR: mmproj model not found: "%MMPROJ%" & pause & exit /b 1

echo Starting Qwen4 with MTP on http://127.0.0.1:8080/v1
echo Model: %MODEL%
echo MTP: %MTP%
echo MTP draft tokens: 2
echo.
echo Verify after loading:
echo   http://127.0.0.1:8080/props

echo Expected: speculative.types = draft-mtp

echo.
echo Press Ctrl+C to stop.

"%SERVER%" ^
  --model "%MODEL%" ^
  --model-draft "%MTP%" ^
  --spec-type draft-mtp ^
  --spec-draft-n-max 2 ^
  --spec-draft-p-min 0.75 ^
  --mmproj "%MMPROJ%" ^
  --lora "%LORAS%" ^
  --host 127.0.0.1 ^
  --port 8080 ^
  --fit on ^
  --fit-ctx 8192 ^
  --parallel 1 ^
  --cpu-moe ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --jinja ^
  --no-webui

endlocal
