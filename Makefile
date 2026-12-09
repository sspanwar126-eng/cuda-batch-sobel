NVCC ?= nvcc
NVCCFLAGS ?= -O3 -std=c++17 -lineinfo -arch=sm_75
TARGET = cuda_batch_sobel
SOURCES = src/main.cpp src/sobel_batch.cu
.PHONY: all clean run sample
all: $(TARGET)
$(TARGET): $(SOURCES)
	$(NVCC) $(NVCCFLAGS) -I"$(CUDA_PATH)/include" $(SOURCES) -lcuda -o $(TARGET)
sample: $(TARGET)
	$(TARGET) --generate --verify
run: $(TARGET)
	$(TARGET) --verify
clean:
	rm -f $(TARGET)