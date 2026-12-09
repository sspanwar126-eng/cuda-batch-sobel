# CUDA Batch Sobel

**Project title:** CUDA Batch Sobel: GPU Edge Detection Across 160 Images

This project applies Sobel edge detection to a batch of 160 grayscale 256 × 256 images. It reads a folder of portable binary grayscale PGM files, packs them into contiguous host memory, transfers the batch to an NVIDIA GPU, computes each pixel in a custom CUDA kernel, copies the result back, and writes one edge map per input. It logs every image name and output checksum, elapsed transfer/kernel/copy time, and an aggregate checksum. An optional CPU reference compares every output pixel against the CUDA result.

## Algorithm and design

For each interior pixel, the kernel loads a 3 × 3 neighborhood and computes standard Sobel gradients:

```
Gx = -p00 + p02 - 2p10 + 2p12 - p20 + p22
Gy = -p00 - 2p01 - p02 + p20 + 2p21 + p22
edge = min(255, floor(sqrt(Gx*Gx + Gy*Gy)))
```

The image border is set to zero. One thread handles one output pixel; blocks contain 256 threads. Images are laid out back-to-back, so the batch uses one host-to-device transfer, one kernel launch, and one device-to-host transfer. This makes data movement explicit and avoids per-image launch overhead. The `.cu` file contains the GPU computation; CPU code handles PGM I/O, deterministic data generation, and optional correctness checking.

## Requirements

- NVIDIA GPU and compatible NVIDIA driver
- CUDA Toolkit (CUDA 11 or newer; `nvcc` and headers)
- C++17 compiler supported by that toolkit
- CMake 3.24+ or GNU Make

## Build

### CMake

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
nvcc -ptx -O3 -std=c++17 -arch=compute_75 src/sobel_batch.cu -o sobel_batch.ptx
```

### Make

```sh
make
nvcc -ptx -O3 -std=c++17 -arch=compute_75 src/sobel_batch.cu -o sobel_batch.ptx
```

For Make, edit `NVCCFLAGS` in the Makefile to set an `-arch=sm_XX` supported by your GPU and toolkit. CMake builds for `sm_75`, `sm_86`, and `sm_89`; change `CUDA_ARCHITECTURES` if needed.

On Windows, `build.ps1` builds the executable and PTX module, generates 160 images, and runs GPU processing with CPU validation:

```powershell
.\build.ps1
```

## Run

Generate 160 synthetic input images, then process them with the CUDA kernel:

```sh
./build/cuda_batch_sobel --generate --verify
```

With Make:

```sh
./cuda_batch_sobel --generate --verify
```

On Windows with CMake:

```powershell
.\build\Release\cuda_batch_sobel.exe --generate --verify
```

To process an existing directory of PGM files:

```sh
./cuda_batch_sobel --count 160 --input data/input --output data/output --verify
```

Useful options: `--count N`, `--width N`, `--height N`, `--input DIR`, `--output DIR`, `--kernel FILE`, `--generate`, `--generate-only`, `--verify`, `--device`, and `--help`. Inputs must be binary grayscale PGM (`P5`), max value 255, and share the selected dimensions.

## Data

`generate_dataset.ps1` creates 160 reproducible synthetic grayscale images. They combine sinusoidal patterns, checker texture, gradients, and a moving circular shape. The generator can recreate them exactly:

```sh
cuda_batch_sobel --generate-only --count 160 --width 256 --height 256 --input data/input
```

Generated PGM files are excluded from the repository; run the generator before processing.

## Evidence and correctness

Each run prints one progress line for every image, including a stable FNV-1a checksum. The final lines identify the CUDA device, batch size, transferred byte count, total GPU-path latency, aggregate checksum, and (with `--verify`) a byte-for-byte CPU reference check over every output pixel. `artifacts/` is reserved for the actual CUDA run log and screenshot. The included host-only verification must not be presented as GPU execution proof; capture an actual CUDA run in the course lab before submitting.

## What I learned

- Batch work can amortize PCIe transfer and launch overhead; keeping per-image outputs still makes processing easy to inspect.
- A 3 × 3 stencil is naturally parallel across pixels, with adjacent threads reading adjacent pixels.
- Measuring transfers, kernel, and copy-back together gives more useful application latency than timing arithmetic alone.
- A CPU reference can check boundary handling and numerical behavior over the full batch.
- PTX lets the NVIDIA driver JIT compile the kernel for the installed GPU while separating it from the host program.

## Submission checklist

1. Public repository: https://github.com/sspanwar126-eng/cuda-batch-sobel
2. Submit the title above, repository URL, actual GPU execution log or screenshot, and project description.
3. Save the real CUDA run log in `artifacts/` before pushing.

**Local environment note (2026-12-09):** this development machine reports an NVIDIA GeForce RTX 4060 and driver/CUDA driver API 13.4, but no `nvcc`/CUDA Toolkit is installed. The source and build script are ready for the course CUDA lab. Actual kernel execution evidence must be captured there; no GPU run is claimed from this machine.