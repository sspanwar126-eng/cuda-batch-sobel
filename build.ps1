$ErrorActionPreference = "Stop"
if (-not (Get-Command nvcc -ErrorAction SilentlyContinue)) { throw "CUDA Toolkit not found: install it or run this script in the course CUDA lab." }
nvcc -O3 -std=c++17 -lineinfo -arch=sm_75 -I "$env:CUDA_PATH\include" src\main.cpp src\sobel_batch.cu -lcuda -o cuda_batch_sobel.exe
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
nvcc -ptx -O3 -std=c++17 -arch=compute_75 src\sobel_batch.cu -o sobel_batch.ptx
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
.\cuda_batch_sobel.exe --generate --verify