// Batched Sobel edge magnitude for packed grayscale images (one byte per pixel).
// One CUDA thread owns one pixel; border pixels are zero. The batch lives contiguously.
#include <math.h>

extern "C" __global__ void sobel_batch(
    const unsigned char* __restrict__ input,
    unsigned char* __restrict__ output,
    int image_count,
    int width,
    int height) {
  const unsigned long long total =
      static_cast<unsigned long long>(image_count) * width * height;
  const unsigned long long index =
      static_cast<unsigned long long>(blockIdx.x) * blockDim.x + threadIdx.x;

  const int image_size = width * height;
  const int local = static_cast<int>(index % image_size);
  const int x = local % width;
  const int y = local / width;
  if (x == 0 || y == 0 || x == width - 1 || y == height - 1) {
    output[index] = 0;
    return;
  }

  const unsigned long long base = index - local;
  const unsigned char* image = input + base;
  const int row = y * width + x;
  const int p00 = image[row - width - 1];
  const int p01 = image[row - width];
  const int p02 = image[row - width + 1];
  const int p10 = image[row - 1];
  const int p12 = image[row + 1];
  const int p20 = image[row + width - 1];
  const int p21 = image[row + width];
  const int p22 = image[row + width + 1];
  const int gx = -p00 + p02 - 2 * p10 + 2 * p12 - p20 + p22;
  const int gy = -p00 - 2 * p01 - p02 + p20 + 2 * p21 + p22;
  const int magnitude = static_cast<int>(sqrtf(static_cast<float>(gx * gx + gy * gy)));
  output[index] = static_cast<unsigned char>(magnitude > 255 ? 255 : magnitude);
}
