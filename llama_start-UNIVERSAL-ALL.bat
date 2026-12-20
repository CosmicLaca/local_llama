@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "DEFAULT_PRESET=universal.ini"
set "DEFAULT_FIT_CTX=8192"
set "DEFAULT_MOE_CACHE_MIB=2048"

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

REM --- Select --fit mode (on/off) ---
echo.
echo Select --fit mode:
echo   1^) on  ^(default^)
echo   2^) off
set "FIT_CHOICE=1"
set /p "FIT_CHOICE=Select --fit by number [1 = on]: "
if "!FIT_CHOICE!"=="" set "FIT_CHOICE=1"
if "!FIT_CHOICE!"=="1" set "FIT_MODE=on"
if /I "!FIT_CHOICE!"=="on" set "FIT_MODE=on"
if "!FIT_CHOICE!"=="2" set "FIT_MODE=off"
if /I "!FIT_CHOICE!"=="off" set "FIT_MODE=off"
if not defined FIT_MODE set "FIT_MODE=on"

REM --- Select fit-ctx (minimum; max is managed by --fit) ---
set "FIT_CTX=%DEFAULT_FIT_CTX%"
set /p "FIT_CTX=Enter --fit-ctx minimum [%DEFAULT_FIT_CTX%]: "
if "!FIT_CTX!"=="" set "FIT_CTX=%DEFAULT_FIT_CTX%"

REM --- Select moe-cache-mib (MiB) for MoE models in INI ---
set "MOE_CACHE_MIB=%DEFAULT_MOE_CACHE_MIB%"
set /p "MOE_CACHE_MIB=Enter moe-cache-mib (MiB) for MoE models [%DEFAULT_MOE_CACHE_MIB%]: "
if "!MOE_CACHE_MIB!"=="" set "MOE_CACHE_MIB=%DEFAULT_MOE_CACHE_MIB%"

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

set "PRESET_SOURCE=%~dp0!PRESET_NAME!"

if not exist "%PRESET_SOURCE%" (
    echo ERROR: Preset INI not found: "%PRESET_SOURCE%"
    pause
    exit /b 1
)

REM --- Create temp INI copy and patch moe-cache-mib (PowerShell used for text replace) ---
set "PRESET=%TEMP%\llama_universal_preset.ini"
copy /Y "%PRESET_SOURCE%" "%PRESET%" >nul
if errorlevel 1 (
    echo WARNING: Could not create temp preset copy. Using original INI.
    set "PRESET=%PRESET_SOURCE%"
) else (
    where powershell >nul 2>&1
    if !errorlevel! equ 0 (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=$env:PRESET; $v=$env:MOE_CACHE_MIB; (Get-Content -LiteralPath $p) -replace '^moe-cache-mib\s*=.*$',('moe-cache-mib = ' + $v) | Set-Content -LiteralPath $p -Encoding ASCII"
        if !errorlevel! neq 0 (
            echo WARNING: Could not patch moe-cache-mib in temp INI. Using original INI values.
            set "PRESET=%PRESET_SOURCE%"
        ) else (
            echo Patched temp preset: moe-cache-mib = !MOE_CACHE_MIB!
        )
    ) else (
        echo WARNING: PowerShell not found. Using original INI values ^(no moe-cache-mib override^).
        set "PRESET=%PRESET_SOURCE%"
    )
)

echo.
echo Starting llama.cpp router on http://127.0.0.1:8080/v1
echo Models directory: "%MODELS%"
echo Preset INI source: "%PRESET_SOURCE%"
echo Preset INI used:    "%PRESET%"
echo fit mode:           %FIT_MODE%
echo fit-ctx minimum:    %FIT_CTX%
echo moe-cache-mib:      %MOE_CACHE_MIB% MiB (patched into temp INI when PowerShell is available)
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

"%SERVER%" --models-dir "%MODELS%" --models-preset "%PRESET%" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port 8080 --fit %FIT_MODE% --fit-ctx %FIT_CTX% -ngl 99 -t 8 --parallel 1 --flash-attn on --jinja --no-webui

endlocal
