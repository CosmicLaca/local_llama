@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "DEFAULT_PRESET=universal.ini"
set "DEFAULT_FIT_CTX=8192"
set "DEFAULT_MOE_CACHE_MIB=2048"
set "DEFAULT_PORT=8080"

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
echo Select --fit mode:
echo   1^) on  ^(default^)
echo   2^) off
set "FIT_CHOICE=1"
set /p "FIT_CHOICE=Select --fit by number [1 = on]: "
if "!FIT_CHOICE!"=="" set "FIT_CHOICE=1"
set "FIT_MODE=on"
if "!FIT_CHOICE!"=="2" set "FIT_MODE=off"
if /I "!FIT_CHOICE!"=="off" set "FIT_MODE=off"
if "!FIT_CHOICE!"=="1" set "FIT_MODE=on"
if /I "!FIT_CHOICE!"=="on" set "FIT_MODE=on"

REM --- Select fit-ctx (minimum; max is managed by --fit) ---
echo.
set "FIT_CTX=%DEFAULT_FIT_CTX%"
set /p "FIT_CTX=Enter --fit-ctx minimum [%DEFAULT_FIT_CTX%]: "
if "!FIT_CTX!"=="" set "FIT_CTX=%DEFAULT_FIT_CTX%"

REM --- Select port ---
set "PORT=%DEFAULT_PORT%"
set /p "PORT=Enter --port [%DEFAULT_PORT%]: "
if "!PORT!"=="" set "PORT=%DEFAULT_PORT%"

REM --- Detect preset INI files ---
set "COUNT=0"
set "DEFAULT_INDEX=0"
for %%F in ("%~dp0*.ini") do (
    set /a COUNT+=1
    set "INI_!COUNT!=%%~nxF"
    if /I "%%~nxF"=="%DEFAULT_PRESET%" set "DEFAULT_INDEX=!COUNT!"
)

set "PRESET_SOURCE=NONE"
set "PRESET_USED=NONE (BAT presets only)"
set "PRESET_FILE="
set "MOE_CACHE_MIB=%DEFAULT_MOE_CACHE_MIB%"

if "%COUNT%"=="0" (
    echo.
    echo No .ini preset files found. Starting with BAT presets only.
) else (
    echo.
    echo Available preset INI files:
    echo   0^) None ^(ignore INI, use BAT presets only^)
    for /L %%I in (1,1,!COUNT!) do (
        echo   %%I^) !INI_%%I!
    )

    if "!DEFAULT_INDEX!"=="0" (
        set "DEFAULT_INDEX=0"
        set "DEFAULT_NAME=None"
    ) else (
        for %%N in (!DEFAULT_INDEX!) do set "DEFAULT_NAME=!INI_%%N!"
    )

    echo.
    set "CHOICE=!DEFAULT_INDEX!"
    set /p "CHOICE=Select preset by number [!DEFAULT_INDEX! = !DEFAULT_NAME!]: "
    if "!CHOICE!"=="" set "CHOICE=!DEFAULT_INDEX!"

    if "!CHOICE!"=="0" (
        set "PRESET_SOURCE=NONE"
    ) else (
        set "PRESET_NAME="
        for %%N in (!CHOICE!) do set "PRESET_NAME=!INI_%%N!"
        if "!PRESET_NAME!"=="" (
            echo Invalid selection "!CHOICE!". Using None ^(BAT presets only^).
            set "PRESET_SOURCE=NONE"
        ) else (
            set "PRESET_SOURCE=%~dp0!PRESET_NAME!"
            if not exist "!PRESET_SOURCE!" (
                echo WARNING: Preset INI not found: "!PRESET_SOURCE!". Using BAT presets only.
                set "PRESET_SOURCE=NONE"
            )
        )
    )

    REM --- Only when an INI is selected: ask/patch moe-cache-mib only if the INI contains it ---
    if /I not "!PRESET_SOURCE!"=="NONE" (
        findstr /I /C:"moe-cache-mib" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 (
            echo.
            set "MOE_CACHE_MIB=%DEFAULT_MOE_CACHE_MIB%"
            set /p "MOE_CACHE_MIB=Enter moe-cache-mib (MiB) for MoE models [%DEFAULT_MOE_CACHE_MIB%]: "
            if "!MOE_CACHE_MIB!"=="" set "MOE_CACHE_MIB=%DEFAULT_MOE_CACHE_MIB%"

            set "PRESET_TMP=%TEMP%\llama_universal_preset.ini"
            copy /Y "!PRESET_SOURCE!" "!PRESET_TMP!" >nul
            if errorlevel 1 (
                echo WARNING: Could not create temp preset copy. Using original INI.
                set "PRESET_USED=!PRESET_SOURCE!"
                set "PRESET_FILE=!PRESET_SOURCE!"
            ) else (
                where powershell >nul 2>&1
                if !errorlevel! equ 0 (
                    powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=$env:PRESET_TMP; $v=$env:MOE_CACHE_MIB; (Get-Content -LiteralPath $p) -replace '^moe-cache-mib\s*=.*$',('moe-cache-mib = ' + $v) | Set-Content -LiteralPath $p -Encoding ASCII"
                    if !errorlevel! neq 0 (
                        echo WARNING: Could not patch moe-cache-mib in temp INI. Using original INI.
                        set "PRESET_USED=!PRESET_SOURCE!"
                        set "PRESET_FILE=!PRESET_SOURCE!"
                    ) else (
                        echo Patched temp preset: moe-cache-mib = !MOE_CACHE_MIB!
                        set "PRESET_USED=!PRESET_TMP!"
                        set "PRESET_FILE=!PRESET_TMP!"
                    )
                ) else (
                    echo WARNING: PowerShell not found. Using original INI values ^(no moe-cache-mib override^).
                    set "PRESET_USED=!PRESET_SOURCE!"
                    set "PRESET_FILE=!PRESET_SOURCE!"
                )
            )
        ) else (
            echo.
            echo Selected INI has no moe-cache-mib preset. Skipping moe-cache-mib prompt.
            set "PRESET_USED=!PRESET_SOURCE!"
            set "PRESET_FILE=!PRESET_SOURCE!"
        )
    )
)

echo.
echo Starting llama.cpp router on http://127.0.0.1:%PORT%/v1
echo Models directory:  "%MODELS%"
echo Preset INI source: %PRESET_SOURCE%
echo Preset INI used:   %PRESET_USED%
echo fit mode:          %FIT_MODE%
echo fit-ctx minimum:   %FIT_CTX%
echo port:              %PORT%
if /I not "%PRESET_SOURCE%"=="NONE" (
    findstr /I /C:"moe-cache-mib" "!PRESET_SOURCE!" >nul 2>&1
    if !errorlevel! equ 0 echo moe-cache-mib:     %MOE_CACHE_MIB% MiB
)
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
echo overrides are loaded from the selected INI via --models-preset (when used).
echo NOTE: --fit is controlled here (bat) only.
echo.

if defined PRESET_FILE (
    "%SERVER%" --models-dir "%MODELS%" --models-preset "!PRESET_FILE!" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port %PORT% --fit %FIT_MODE% --fit-ctx %FIT_CTX% -ngl 99 -t 8 --parallel 1 --flash-attn on --jinja --no-webui
) else (
    "%SERVER%" --models-dir "%MODELS%" --models-max 1 --models-autoload --mmproj-auto --host 127.0.0.1 --port %PORT% --fit %FIT_MODE% --fit-ctx %FIT_CTX% -ngl 99 -t 8 --parallel 1 --flash-attn on --jinja --no-webui
)

endlocal
