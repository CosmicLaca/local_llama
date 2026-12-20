@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "DEFAULT_PRESET=universal.ini"
set "DEFAULT_FIT_CTX=8192"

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

echo.
echo ==================================================
echo   llama.cpp UNIVERSAL launcher
echo ==================================================
echo.

REM --- Select fit-ctx (minimum; max is managed by --fit) ---
set "FIT_CTX=%DEFAULT_FIT_CTX%"
set /p "FIT_CTX=Enter --fit-ctx minimum [%DEFAULT_FIT_CTX%]: "
if "!FIT_CTX!"=="" set "FIT_CTX=%DEFAULT_FIT_CTX%"

REM --- Select preset INI ---
echo.
echo Available preset INI files:
set "COUNT=0"
set "DEFAULT_INDEX=0"
for %%F in ("%~dp0*.ini") do (
    set /a COUNT+=1
    set "INI_!COUNT!=%%~nxF"
    if /I "%%~nxF"=="%DEFAULT_PRESET%" set "DEFAULT_INDEX=!COUNT!"
    echo   !COUNT!^) %%~nxF
)

if "%COUNT%"=="0" (
    echo ERROR: No .ini preset files found in "%~dp0"
    pause
    exit /b 1
)

if "%DEFAULT_INDEX%"=="0" set "DEFAULT_INDEX=1"

echo.
set "CHOICE=%DEFAULT_INDEX%"
for %%N in (!DEFAULT_INDEX!) do set "DEFAULT_NAME=!INI_%%N!"
set /p "CHOICE=Select preset by number [%DEFAULT_INDEX% = !DEFAULT_NAME!]: "
if "!CHOICE!"=="" set "CHOICE=%DEFAULT_INDEX%"

for %%N in (!CHOICE!) do set "PRESET_NAME=!INI_%%N!"
if "!PRESET_NAME!"=="" (
    echo Invalid selection "!CHOICE!". Using default: %DEFAULT_PRESET%
    set "PRESET_NAME=%DEFAULT_PRESET%"
)

set "PRESET=%~dp0!PRESET_NAME!"

if not exist "%PRESET%" (
    echo ERROR: Preset INI not found: "%PRESET%"
    pause
    exit /b 1
)

echo.
echo Starting llama.cpp router on http://127.0.0.1:8080/v1
echo Models directory: "%MODELS%"
echo Preset INI: "%PRESET%"
echo fit-ctx minimum: %FIT_CTX%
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
echo overrides are loaded from the selected INI via --models-preset.
echo NOTE: --fit is controlled here (bat) only. Cache/context limits are fit-managed.
echo.

"%SERVER%" --models-dir "%MODELS%" --models-preset "%PRESET%" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port 8080 --fit on --fit-ctx %FIT_CTX% -ngl 99 -t 8 --parallel 1 --flash-attn on --jinja --no-webui

endlocal
