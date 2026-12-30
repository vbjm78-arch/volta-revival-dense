# Windows 10 (MSVC + CUDA 12.9) Port — `sm_70` / Tesla V100

This fork adapts [`ddominet/volta-revival-dense`](https://github.com/ddominet/volta-revival-dense) (`v5.1.4`) to build and run natively on **64-bit Windows 10** with **Tesla V100 (`sm_70`)**, keeping the Linux build untouched behind `#ifdef _WIN32` / `#ifdef _MSC_VER` guards.

## Requirements

- Windows 10/11 x64
- Tesla V100 32 GB (`sm_70`)
- Visual Studio 2022 (or Build Tools) with C++ x64 toolchain (`MSVC 14.44+`)
- CUDA Toolkit **12.8 or 12.9** (CUDA 13.x removed `sm_70`)
- CMake 3.28+ (bundled with VS2022) and Ninja
- FFmpeg shared dev build (`libavformat >= 60`, `libavcodec >= 60`, `libavutil >= 58`, `libswscale >= 7`), e.g. from [BtbN/FFmpeg-Builds](https://github.com/BtbN/FFmpeg-Builds) unpacked into `deps\ffmpeg\`

CUTLASS `v4.4.2` and static `libcurl` (`curl-8_11_1`, with native Windows TLS via Schannel) are fetched automatically by CMake `FetchContent`.

## Build

```cmd
build-windows.cmd
```

Override defaults with environment variables if needed:
- `CUDA_PATH` (default: `C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.9`)
- `FFMPEG_ROOT` (default: `<repo>\deps\ffmpeg`)
- `BUILD_DIR` (default: `<repo>\build-v100-win`)

Outputs are written to `build-v100-win\apps\`:
- `ninfer.exe`
- `ninfer-serve.exe`
- `ninfer-perplexity.exe`
- `ninfer-muse-bench.exe`
- FFmpeg runtime DLLs

## Models & Running

Only `.ninfer` container files (v2/v3/v4) are supported (not `.gguf`). Place downloaded models in `models\` and run:

- `scripts\windows\start-muse-512k-vision.bat`
- `scripts\windows\start-muse-uncensored-512k-vision.bat` (auto-enables `NINFER_MUSE_RIDGE=1` if the `.ridge` map is placed next to the model)

Set `GPU_INDEX` (default `0`) or `PORT` (default `8080`) before launching if needed.

`ninfer-serve.exe` is an OpenAI/Anthropic-compatible HTTP API server (no built-in web UI; `GET /` returning `404` is expected). Check `GET /health`, `GET /status`, and `GET /v1/models`.

## Summary of Changes vs Upstream `v5.1.4`

- **CMake (`CMakeLists.txt`, `src/CMakeLists.txt`)**:
  - Added MSVC flags (`/utf-8`, `/bigobj`, `/permissive-`, `WIN32_LEAN_AND_MEAN`, `NOMINMAX`, `_CRT_SECURE_NO_WARNINGS`) and CUDA `-Xcompiler=/utf-8,/bigobj,/permissive-`.
  - Replaced `PkgConfig` on `WIN32` with `FFMPEG_ROOT` interface target and static `FetchContent` `libcurl` (`CURL_USE_SCHANNEL=ON`).
  - Added `UTF8PROC_STATIC` for `ninfer_text` and `ws2_32` linkage for `ninfer_media_acquire` / `ninfer_serve`.
- **POSIX → Win32**:
  - `src/artifact/reader.cpp`: `MappedFile` implemented via `CreateFileW` / `GetFileSizeEx` / `CreateFileMappingW` / `MapViewOfFile` / `DiscardVirtualMemory` / `ReadFile` (`OVERLAPPED`).
  - `src/product/logging/logging.cpp`: `localtime_s`, `_isatty(_fileno(stderr))`.
  - `src/product/logging/startup_log.cpp`: `GetConsoleScreenBufferInfo` for terminal width.
  - `src/product/media_acquire/acquire.cpp`: `winsock2.h`/`ws2tcpip.h` and `relative.generic_string().starts_with("..")`.
  - `src/runtime/engine/context_cost.cpp`, `src/serve/request_log.cpp`: `_getpid()`.
  - `apps/perplexity/main.cpp`: `gmtime_s`.
  - `apps/muse_bench/ridge_eval.h`: `_putenv_s`.
- **MSVC / NVCC compatibility**:
  - Replaced `unsigned __int128` with `_umul128` in `src/runtime/contract/types.h` and `src/runtime/engine/context_cost.cpp`.
  - Worked around MSVC `C2719` (`alignas(128)` by-value `__global__` parameter) in unused SM120 TMA kernels (`nvfp4_w4a4_tma.{cu,cuh}`, `nvfp4_linear_swiglu_w4a4_tma.{cu,cuh}`).
  - Replaced `constexpr float kNegInf = -INFINITY` with `-std::numeric_limits<float>::infinity()` in `direct_i8_volta.cuh`, `gqa_attention_volta_paged_prefill.cu`, and `sliding_window/volta.cuh`.
  - Captured `[kSmem]` explicitly in `sliding_window/launch.cu` (`C3493`).
  - Replaced `= default` on explicit specializations of move operations with explicit bodies in `src/targets/qwen3_6/impl/runtime/api_impl.h` and `program.h` (`LNK2019`).
