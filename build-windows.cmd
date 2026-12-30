@echo off
setlocal

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

if not defined FFMPEG_ROOT set "FFMPEG_ROOT=%ROOT%\deps\ffmpeg"
if not defined BUILD_DIR set "BUILD_DIR=%ROOT%\build-v100-win"
if not defined CUDA_PATH set "CUDA_PATH=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.9"

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if exist "%VSWHERE%" (
    for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS_INSTALL=%%i"
)
if not defined VS_INSTALL set "VS_INSTALL=%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools"

set "VS_DEV=%VS_INSTALL%\Common7\Tools\VsDevCmd.bat"
set "CMAKE=%VS_INSTALL%\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
if not exist "%CMAKE%" set "CMAKE=cmake"

if not exist "%VS_DEV%" (
    echo [ERROR] Visual Studio Developer Command Prompt not found: "%VS_DEV%"
    exit /b 1
)
if not exist "%CUDA_PATH%\bin\nvcc.exe" (
    echo [ERROR] nvcc.exe not found at "%CUDA_PATH%\bin\nvcc.exe". Set CUDA_PATH to CUDA 12.8 or 12.9.
    exit /b 1
)
if not exist "%FFMPEG_ROOT%\include\libavcodec\avcodec.h" (
    echo [ERROR] FFmpeg dev headers not found at "%FFMPEG_ROOT%". Set FFMPEG_ROOT or unpack FFmpeg shared build to deps\ffmpeg.
    exit /b 1
)

call "%VS_DEV%" -arch=x64 -host_arch=x64 || exit /b 1

"%CMAKE%" -G Ninja ^
  -S "%ROOT%" ^
  -B "%BUILD_DIR%" ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_CUDA_ARCHITECTURES=70 ^
  -DCMAKE_CUDA_COMPILER="%CUDA_PATH%\bin\nvcc.exe" ^
  -DFFMPEG_ROOT="%FFMPEG_ROOT%" ^
  -DNINFER_BUILD_APPS=ON ^
  -DBUILD_TESTING=OFF ^
  -DNINFER_BUILD_BENCHMARKS=OFF || exit /b 1

"%CMAKE%" --build "%BUILD_DIR%" --config Release || exit /b 1

copy /Y "%FFMPEG_ROOT%\bin\*.dll" "%BUILD_DIR%\apps\" >nul 2>&1
echo Build completed successfully: "%BUILD_DIR%\apps"
