@echo off
setlocal
chcp 65001 >nul

set "ROOT=%~dp0..\.."
set "SERVER=%ROOT%\build-v100-win\apps\ninfer-serve.exe"
set "MODEL=%ROOT%\models\Muse-Glimmer-1.5-30B-NVFP4-ninferall-v4.ninfer"
if not defined GPU_INDEX set "GPU_INDEX=0"
if not defined PORT set "PORT=8080"

if not exist "%SERVER%" (
    echo [ERROR] Server not found: "%SERVER%"
    pause
    exit /b 1
)
if not exist "%MODEL%" (
    echo [ERROR] Model not found: "%MODEL%"
    pause
    exit /b 1
)

echo Starting Muse-Glimmer-1.5-30B (base, 512K, vision, DFlash2)...
"%SERVER%" "%MODEL%" ^
  --device %GPU_INDEX% ^
  --host 0.0.0.0 ^
  --port %PORT% ^
  --max-context 524288 ^
  --max-concurrency 4 ^
  --pending-timeout-ms 900000 ^
  --kv-dtype int8 ^
  --spec dflash2 ^
  --draft-tokens 7 ^
  --preserve-thinking ^
  --default-max-tokens 524288 ^
  --host-kv-mib 2048 ^
  --host-state-slots 4 ^
  --vision

pause
