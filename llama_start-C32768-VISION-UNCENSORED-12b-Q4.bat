@echo off
setlocal
cd /d "%~dp0"

REM Folders are expected to match the layout of the original launcher:
REM   .\llama\llama-server.exe
REM   .\models\gemma-4-12b-it-uncensored-Q4_K_M.gguf
REM   .\models\mmproj-gemma-4-12B-it-bf16.gguf

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "MODEL=%MODELS%\gemma-4-12b-it-uncensored-Q4_K_M.gguf"
set "MMPROJ=%MODELS%\mmproj-gemma-4-12B-it-bf16.gguf"

if not exist "%SERVER%" (
    echo ERROR: llama-server.exe not found:
    echo "%SERVER%"
    pause
    exit /b 1
)

if not exist "%MODEL%" (
    echo ERROR: Gemma model not found:
    echo "%MODEL%"
    pause
    exit /b 1
)

if not exist "%MMPROJ%" (
    echo ERROR: mmproj file not found:
    echo "%MMPROJ%"
    pause
    exit /b 1
)

echo.
echo Starting Gemma 3 12B Vision server for Cherry Studio...
echo API endpoint: http://127.0.0.1:8080/v1
echo Model: %MODEL%
echo Vision projector: %MMPROJ%
echo.
echo Keep this window open while using Cherry Studio.
echo Stop the server with Ctrl+C.
echo.

"%SERVER%" ^
  --model "%MODEL%" ^
  --mmproj "%MMPROJ%" ^
  --alias "gemma-4-12b-it-uncensored-Q4_K_M" ^
  --host 127.0.0.1 ^
  --port 8080 ^
  --ctx-size 32768 ^
  --n-gpu-layers 99 ^
  --flash-attn on ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --jinja ^
  --no-webui

echo.
echo llama-server stopped. Exit code: %ERRORLEVEL%
pause
endlocal
