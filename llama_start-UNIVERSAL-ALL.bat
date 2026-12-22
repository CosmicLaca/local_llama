@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

set "MODELS=%~dp0models"
set "SERVER=%~dp0llama\llama-server.exe"
set "DEFAULT_PRESET=universal.ini"
set "DEFAULT_FIT_CTX=8192"
set "DEFAULT_MOE_CACHE_MIB=2048"
set "DEFAULT_MOE_CACHE_CPU_SHARE=0.9"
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
set "MOE_CACHE_CPU_SHARE=%DEFAULT_MOE_CACHE_CPU_SHARE%"
set "CPU_MOE=Default"
set "CACHE_TYPE=Default (INI)"
set "OVERRIDE_CPU_MOE="
set "OVERRIDE_MOE_CACHE_MIB="
set "OVERRIDE_MOE_CACHE_CPU_SHARE="
set "OVERRIDE_CACHE_TYPE_K="
set "OVERRIDE_CACHE_TYPE_V="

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

    REM --- Only when an INI is selected: detect supported keys and ask overrides ---
    if /I not "!PRESET_SOURCE!"=="NONE" (
        set "HAS_CPU_MOE=0"
        set "HAS_MOE_CACHE_MIB=0"
        set "HAS_MOE_CACHE_CPU_SHARE=0"
        set "HAS_CACHE_TYPE_K=0"
        set "HAS_CACHE_TYPE_V=0"
        findstr /I /R "^cpu-moe" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 set "HAS_CPU_MOE=1"
        findstr /I /R "^moe-cache-mib" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 set "HAS_MOE_CACHE_MIB=1"
        findstr /I /R "^moe-cache-cpu-share" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 set "HAS_MOE_CACHE_CPU_SHARE=1"
        findstr /I /R "^cache-type-k" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 set "HAS_CACHE_TYPE_K=1"
        findstr /I /R "^cache-type-v" "!PRESET_SOURCE!" >nul 2>&1
        if !errorlevel! equ 0 set "HAS_CACHE_TYPE_V=1"

        if "!HAS_CPU_MOE!"=="1" (
            echo.
            echo Select cpu-moe value:
            echo   1^) Default ^(keep INI values^)
            echo   2^) true
            echo   3^) false
            set "CPU_MOE_CHOICE=1"
            set /p "CPU_MOE_CHOICE=Select cpu-moe by number [1 = Default]: "
            if "!CPU_MOE_CHOICE!"=="" set "CPU_MOE_CHOICE=1"
            if "!CPU_MOE_CHOICE!"=="1" set "CPU_MOE=Default"
            if /I "!CPU_MOE_CHOICE!"=="Default" set "CPU_MOE=Default"
            if "!CPU_MOE_CHOICE!"=="2" set "CPU_MOE=true"
            if /I "!CPU_MOE_CHOICE!"=="true" set "CPU_MOE=true"
            if "!CPU_MOE_CHOICE!"=="3" set "CPU_MOE=false"
            if /I "!CPU_MOE_CHOICE!"=="false" set "CPU_MOE=false"
            if /I not "!CPU_MOE!"=="Default" set "OVERRIDE_CPU_MOE=!CPU_MOE!"
        ) else (
            echo.
            echo Selected INI has no cpu-moe preset. Skipping cpu-moe prompt.
        )

        if "!HAS_MOE_CACHE_MIB!"=="1" (
            echo.
            set "MOE_CACHE_MIB_INPUT=Default"
            set /p "MOE_CACHE_MIB_INPUT=Enter moe-cache-mib MiB [Default = keep INI values]: "
            if "!MOE_CACHE_MIB_INPUT!"=="" set "MOE_CACHE_MIB_INPUT=Default"
            if /I not "!MOE_CACHE_MIB_INPUT!"=="Default" (
                set "OVERRIDE_MOE_CACHE_MIB=!MOE_CACHE_MIB_INPUT!"
                set "MOE_CACHE_MIB=!MOE_CACHE_MIB_INPUT!"
            ) else (
                set "MOE_CACHE_MIB=Default (INI)"
            )
        ) else (
            echo Selected INI has no moe-cache-mib preset. Skipping moe-cache-mib prompt.
        )

        if "!HAS_MOE_CACHE_CPU_SHARE!"=="1" (
            echo.
            set "MOE_CACHE_CPU_SHARE_INPUT=Default"
            set /p "MOE_CACHE_CPU_SHARE_INPUT=Enter moe-cache-cpu-share [Default = keep INI values, e.g. 0.9]: "
            if "!MOE_CACHE_CPU_SHARE_INPUT!"=="" set "MOE_CACHE_CPU_SHARE_INPUT=Default"
            if /I not "!MOE_CACHE_CPU_SHARE_INPUT!"=="Default" (
                set "OVERRIDE_MOE_CACHE_CPU_SHARE=!MOE_CACHE_CPU_SHARE_INPUT!"
                set "MOE_CACHE_CPU_SHARE=!MOE_CACHE_CPU_SHARE_INPUT!"
            ) else (
                set "MOE_CACHE_CPU_SHARE=Default (INI)"
            )
        ) else (
            echo Selected INI has no moe-cache-cpu-share preset. Skipping moe-cache-cpu-share prompt.
        )

        if "!HAS_CACHE_TYPE_K!"=="1" (
            set "HAS_CACHE_TYPE=1"
        ) else if "!HAS_CACHE_TYPE_V!"=="1" (
            set "HAS_CACHE_TYPE=1"
        ) else (
            set "HAS_CACHE_TYPE=0"
        )

        if "!HAS_CACHE_TYPE!"=="1" (
            echo.
            echo Select KV cache type ^(cache-type-k / cache-type-v^):
            echo   1^) Default ^(keep INI values^)
            echo   2^) q4_0
            echo   3^) q8_0
            echo   4^) f16
            set "CACHE_TYPE_CHOICE=1"
            set /p "CACHE_TYPE_CHOICE=Select cache type by number [1 = Default]: "
            if "!CACHE_TYPE_CHOICE!"=="" set "CACHE_TYPE_CHOICE=1"
            set "CACHE_TYPE=Default (INI)"
            if "!CACHE_TYPE_CHOICE!"=="1" set "CACHE_TYPE=Default (INI)"
            if /I "!CACHE_TYPE_CHOICE!"=="Default" set "CACHE_TYPE=Default (INI)"
            if "!CACHE_TYPE_CHOICE!"=="2" set "CACHE_TYPE=q4_0"
            if /I "!CACHE_TYPE_CHOICE!"=="q4_0" set "CACHE_TYPE=q4_0"
            if "!CACHE_TYPE_CHOICE!"=="3" set "CACHE_TYPE=q8_0"
            if /I "!CACHE_TYPE_CHOICE!"=="q8_0" set "CACHE_TYPE=q8_0"
            if "!CACHE_TYPE_CHOICE!"=="4" set "CACHE_TYPE=f16"
            if /I "!CACHE_TYPE_CHOICE!"=="f16" set "CACHE_TYPE=f16"
            if /I not "!CACHE_TYPE!"=="Default (INI)" (
                if "!HAS_CACHE_TYPE_K!"=="1" set "OVERRIDE_CACHE_TYPE_K=!CACHE_TYPE!"
                if "!HAS_CACHE_TYPE_V!"=="1" set "OVERRIDE_CACHE_TYPE_V=!CACHE_TYPE!"
            )
        ) else (
            echo Selected INI has no cache-type-k/cache-type-v preset. Skipping cache type prompt.
        )

        REM --- Apply overrides to a temp INI copy only when needed ---
        if defined OVERRIDE_CPU_MOE set "NEED_PATCH=1"
        if defined OVERRIDE_MOE_CACHE_MIB set "NEED_PATCH=1"
        if defined OVERRIDE_MOE_CACHE_CPU_SHARE set "NEED_PATCH=1"
        if defined OVERRIDE_CACHE_TYPE_K set "NEED_PATCH=1"
        if defined OVERRIDE_CACHE_TYPE_V set "NEED_PATCH=1"

        if defined NEED_PATCH (
            set "PRESET_TMP=%TEMP%\llama_universal_preset.ini"
            copy /Y "!PRESET_SOURCE!" "!PRESET_TMP!" >nul
            if errorlevel 1 (
                echo WARNING: Could not create temp preset copy. Using original INI.
                set "PRESET_USED=!PRESET_SOURCE!"
                set "PRESET_FILE=!PRESET_SOURCE!"
            ) else (
                where powershell >nul 2>&1
                if !errorlevel! equ 0 (
                    powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=$env:PRESET_TMP; $t=Get-Content -LiteralPath $p -Raw; if($env:OVERRIDE_CPU_MOE){ $t=[regex]::Replace($t,'(?m)^cpu-moe\s*=.*$','cpu-moe = ' + $env:OVERRIDE_CPU_MOE) }; if($env:OVERRIDE_MOE_CACHE_MIB){ $t=[regex]::Replace($t,'(?m)^moe-cache-mib\s*=.*$','moe-cache-mib = ' + $env:OVERRIDE_MOE_CACHE_MIB) }; if($env:OVERRIDE_MOE_CACHE_CPU_SHARE){ $t=[regex]::Replace($t,'(?m)^moe-cache-cpu-share\s*=.*$','moe-cache-cpu-share = ' + $env:OVERRIDE_MOE_CACHE_CPU_SHARE) }; if($env:OVERRIDE_CACHE_TYPE_K){ $t=[regex]::Replace($t,'(?m)^cache-type-k\s*=.*$','cache-type-k = ' + $env:OVERRIDE_CACHE_TYPE_K) }; if($env:OVERRIDE_CACHE_TYPE_V){ $t=[regex]::Replace($t,'(?m)^cache-type-v\s*=.*$','cache-type-v = ' + $env:OVERRIDE_CACHE_TYPE_V) }; Set-Content -LiteralPath $p -Value $t -Encoding ASCII"
                    if !errorlevel! neq 0 (
                        echo WARNING: Could not patch temp INI. Using original INI.
                        set "PRESET_USED=!PRESET_SOURCE!"
                        set "PRESET_FILE=!PRESET_SOURCE!"
                    ) else (
                        echo Patched temp preset overrides.
                        set "PRESET_USED=!PRESET_TMP!"
                        set "PRESET_FILE=!PRESET_TMP!"
                    )
                ) else (
                    echo WARNING: PowerShell not found. Using original INI values ^(no overrides^).
                    set "PRESET_USED=!PRESET_SOURCE!"
                    set "PRESET_FILE=!PRESET_SOURCE!"
                )
            )
        ) else (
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
    if "%HAS_CPU_MOE%"=="1" echo cpu-moe:           %CPU_MOE%
    if "%HAS_MOE_CACHE_MIB%"=="1" echo moe-cache-mib:     %MOE_CACHE_MIB%
    if "%HAS_MOE_CACHE_CPU_SHARE%"=="1" echo moe-cache-cpu-share: %MOE_CACHE_CPU_SHARE%
    if "%HAS_CACHE_TYPE%"=="1" echo cache-type-k/v:    %CACHE_TYPE%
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
