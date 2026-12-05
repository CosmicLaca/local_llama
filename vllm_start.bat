@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"

set "MODEL_ROOT=H:\Comfy_P313_CU130\models\LLM"
set "VENV_SCRIPTS=%~dp0venv\Scripts"
set "VCVARS64=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"
set "VCVARSALL=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvarsall.bat"

if not exist "%VCVARSALL%" (
    echo ERROR: Visual Studio 2022 C++ Build Tools are incomplete.
    echo Install or repair the MSVC v143 x64/x86 build tools and a Windows SDK.
    exit /b 1
)
call "%VCVARS64%" >nul
where cl.exe >nul 2>&1 || (
    echo ERROR: Visual Studio 2022 did not initialize cl.exe.
    exit /b 1
)

set "CUDA_HOME=D:\Software\System\CUDA\V13.0"
set "CUDA_ROOT=D:\Software\System\CUDA\V13.0"
set "CUDA_PATH=D:\Software\System\CUDA\V13.0"
set "CUDA_LIB_PATH=D:\Software\System\CUDA\V13.0"
set "PATH=%VENV_SCRIPTS%;%CUDA_HOME%\bin\x64;%CUDA_HOME%\bin;%PATH%"
set "VLLM=%~dp0venv\Scripts\vllm.exe"
set "VLLM_PORT=8001"
set "VLLM_SERVER_DEV_MODE=1"
set "VLLM_GPU_MEMORY_UTILIZATION=0.70"
set "VLLM_MAX_MODEL_LEN=8192"
set "MODEL_LIST=%TEMP%\primere_vllm_models_%RANDOM%%RANDOM%.txt"

if not exist "%VLLM%" (
    echo ERROR: vLLM executable not found: %VLLM%
    echo Install the Windows CUDA vLLM wheel into H:\LLM\venv first.
    exit /b 1
)

if not exist "%MODEL_ROOT%" (
    echo ERROR: Hugging Face model directory not found: %MODEL_ROOT%
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$models = @(Get-ChildItem -LiteralPath '%MODEL_ROOT%' -Filter config.json -File -Recurse | ForEach-Object { try { $config = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json; $architectures = @($config.architectures) -join ' '; $modelDirectory = $_.Directory; $hasWeights = @(Get-ChildItem -LiteralPath $modelDirectory.FullName -File -ErrorAction Stop | Where-Object { $_.Name -eq 'pytorch_model.bin' -or $_.Name -eq 'model.safetensors' -or $_.Name -like 'model-*.safetensors' }).Count -gt 0; if ($architectures -match 'ForCausalLM' -and $hasWeights) { [PSCustomObject]@{ Name = $modelDirectory.Name; Path = $modelDirectory.FullName; Repository = $config._name_or_path } } } catch {} }); $entries = @($models | ForEach-Object { [PSCustomObject]@{ DisplayName = $_.Name; BaseName = $_.Name; BasePath = $_.Path; AdapterPath = '-'; LoraRank = 0 } }); Get-ChildItem -LiteralPath '%MODEL_ROOT%' -Filter adapter_config.json -File -Recurse | ForEach-Object { try { $adapterConfig = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json; $adapterDirectory = $_.Directory; $adapterWeights = Join-Path $adapterDirectory.FullName 'adapter_model.safetensors'; $baseRepository = [string]$adapterConfig.base_model_name_or_path; $baseName = $baseRepository.TrimEnd('/').Split('/')[-1]; $baseModel = @($models | Where-Object { $_.Name -eq $baseName -or $_.Repository -eq $baseRepository -or $_.Repository -eq $baseName })[0]; if ((Test-Path -LiteralPath $adapterWeights) -and $null -ne $baseModel) { $rank = [int]$adapterConfig.r; if ($rank -le 8) { $rank = 8 } elseif ($rank -le 16) { $rank = 16 } elseif ($rank -le 32) { $rank = 32 } elseif ($rank -le 64) { $rank = 64 } elseif ($rank -le 128) { $rank = 128 } elseif ($rank -le 256) { $rank = 256 } else { $rank = 512 }; $entries += [PSCustomObject]@{ DisplayName = $adapterDirectory.Name; BaseName = $baseModel.Name; BasePath = $baseModel.Path; AdapterPath = $adapterDirectory.FullName; LoraRank = $rank } } } catch {} }; $i = 0; $entries | Sort-Object DisplayName | ForEach-Object { $i++; '{0}|{1}|{2}|{3}|{4}|{5}' -f $i, $_.DisplayName, $_.BaseName, $_.BasePath, $_.AdapterPath, $_.LoraRank }" > "%MODEL_LIST%"

set "MODEL_COUNT=0"
for /f "usebackq tokens=1,2,* delims=|" %%A in ("%MODEL_LIST%") do (
    set /a MODEL_COUNT+=1
    echo   %%A. %%B
)

if "%MODEL_COUNT%"=="0" (
    echo No compatible causal-language-model folders with local weights were found.
    echo A PromptEnhancing LoRA also requires its matching local base-model folder.
    del "%MODEL_LIST%" >nul 2>&1
    exit /b 1
)

echo.
echo Select one Hugging Face model to load in vLLM.
echo Only the selected model is loaded into VRAM. Press Ctrl+C to stop the server.
set /p "MODEL_SELECTION=Model number: "

echo(%MODEL_SELECTION%| findstr /r "^[1-9][0-9]*$" >nul || (
    echo ERROR: Enter a listed number.
    del "%MODEL_LIST%" >nul 2>&1
    exit /b 1
)

set "MODEL_PATH="
set "MODEL_NAME="
set "MODEL_BASE_NAME="
set "MODEL_ADAPTER="
set "MODEL_LORA_RANK="
for /f "tokens=1-6 delims=|" %%A in ('findstr /b /c:"%MODEL_SELECTION%|" "%MODEL_LIST%"') do (
    set "MODEL_NAME=%%B"
    set "MODEL_BASE_NAME=%%C"
    set "MODEL_PATH=%%D"
    set "MODEL_ADAPTER=%%E"
    set "MODEL_LORA_RANK=%%F"
)
del "%MODEL_LIST%" >nul 2>&1

if not defined MODEL_PATH (
    echo ERROR: The selected model number is not available.
    exit /b 1
)

echo.
echo Starting vLLM on http://127.0.0.1:%VLLM_PORT%/v1
echo Model: %MODEL_NAME%
echo Model path: %MODEL_PATH%
echo.
if not "%MODEL_ADAPTER%"=="-" (
    echo Base model: %MODEL_BASE_NAME%
    echo PromptEnhancing adapter: %MODEL_ADAPTER%
    echo.
    "%VLLM%" serve "%MODEL_PATH%" --served-model-name "%MODEL_BASE_NAME%" --host 127.0.0.1 --port %VLLM_PORT% --dtype bfloat16 --max-model-len %VLLM_MAX_MODEL_LEN% --gpu-memory-utilization %VLLM_GPU_MEMORY_UTILIZATION% --enable-lora --max-lora-rank %MODEL_LORA_RANK% --lora-modules "%MODEL_NAME%=%MODEL_ADAPTER%"
) else (
    "%VLLM%" serve "%MODEL_PATH%" --served-model-name "%MODEL_NAME%" --host 127.0.0.1 --port %VLLM_PORT% --dtype bfloat16 --max-model-len %VLLM_MAX_MODEL_LEN% --gpu-memory-utilization %VLLM_GPU_MEMORY_UTILIZATION%
)

endlocal