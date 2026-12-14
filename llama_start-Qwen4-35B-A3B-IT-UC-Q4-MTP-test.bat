@echo off
setlocal

set "LLAMA_DIR=H:\LLM\llama"
set "MODEL_DIR=H:\LLM\models\Qwen4-35B-A3B-IT-UC-Q4"
set "MODEL=%MODEL_DIR%\Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf"
set "DRAFT=%MODEL_DIR%\mtp-Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf"
set "MMPROJ=%MODEL_DIR%\mmproj-Qwen4-35B-A3B-Uncensored-BF16.gguf"

echo Starting Qwen4 with MTP on http://127.0.0.1:8080/v1
echo Model: %MODEL%
echo MTP: %DRAFT%
echo MTP draft tokens: 2
echo.

"%LLAMA_DIR%\llama-server.exe" ^
  --model "%MODEL%" ^
  --model-draft "%DRAFT%" ^
  --spec-type draft-mtp ^
  --spec-draft-n-max 2 ^
  --spec-draft-p-min 0.75 ^
  --mmproj "%MMPROJ%" ^
  --alias Qwen4-35B-A3B-IT-UC-Q4 ^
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

pause

# .\llama\llama-cli -m .\models\Qwen4-35B-A3B-IT-UC-Q4\Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf -md .\models\Qwen4-35B-A3B-IT-UC-Q4\mtp-Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf --spec-type draft-mtp --spec-draft-n-max 3 --reasoning off -p "Write one sentence about Saturn."