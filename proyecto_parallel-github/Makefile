
NVCC := nvcc
INCLUDES := -Iinclude
CFLAGS := -O2
TARGET := bin/conv
CUDA_SRCS := src/main.cu src/grayscale.cpp src/sobel.cpp src/ppm.cpp
CPU_TARGET := bin/conv_cpu
CPU_SRCS := src/main_cpu.cpp src/grayscale.cpp src/sobel.cpp src/ppm.cpp

all: $(TARGET)

$(TARGET): $(CUDA_SRCS)
	@mkdir -p $(dir $@)
	$(NVCC) $(CFLAGS) $(INCLUDES) $(CUDA_SRCS) -o $@

cpu: $(CPU_TARGET)

$(CPU_TARGET): $(CPU_SRCS)
	@mkdir -p $(dir $@)
	g++ $(CFLAGS) $(INCLUDES) -std=c++11 $(CPU_SRCS) -o $@

clean:
	rm -rf bin/* results/*

.PHONY: all clean cpu
