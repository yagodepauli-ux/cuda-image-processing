#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <chrono>
#include <cuda_runtime.h>
#include "ppm.h"
#include "grayscale.h"
#include "sobel.h"

// GPU grayscale kernel
__global__ void grayscale_kernel(const unsigned char* d_in, unsigned char* d_out, int width, int height) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= width || y >= height) return;
    int idx = y * width + x;
    int off = idx * 3;
    unsigned char r = d_in[off+0];
    unsigned char g = d_in[off+1];
    unsigned char b = d_in[off+2];
    unsigned char gray = (unsigned char)(0.299f * r + 0.587f * g + 0.114f * b);
    d_out[off+0] = gray;
    d_out[off+1] = gray;
    d_out[off+2] = gray;
}

// GPU wrapper: allocates device memory, launches kernel, measures time
float gpu_grayscale(const PPMImage* in, PPMImage* out) {
    int width = in->width;
    int height = in->height;
    size_t bytes = (size_t)width * height * 3;

    unsigned char *d_in = nullptr, *d_out = nullptr;
    cudaMalloc((void**)&d_in, bytes);
    cudaMalloc((void**)&d_out, bytes);
    cudaMemcpy(d_in, in->data, bytes, cudaMemcpyHostToDevice);

    dim3 block(16,16);
    dim3 grid((width + block.x - 1)/block.x, (height + block.y - 1)/block.y);

    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);
    cudaEventRecord(start);

    grayscale_kernel<<<grid, block>>>(d_in, d_out, width, height);
    cudaEventRecord(stop);
    cudaEventSynchronize(stop);
    float ms = 0.0f;
    cudaEventElapsedTime(&ms, start, stop);

    cudaMemcpy(out->data, d_out, bytes, cudaMemcpyDeviceToHost);

    cudaFree(d_in);
    cudaFree(d_out);
    cudaEventDestroy(start);
    cudaEventDestroy(stop);
    return ms;
}

// GPU Sobel kernel (3x3) using global memory for kernel weights.
__global__ void sobel_kernel(const unsigned char* d_in, unsigned char* d_out, const int* d_gx, const int* d_gy, int width, int height) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= width || y >= height) return;

    int sum_x = 0;
    int sum_y = 0;
    for (int ky = -1; ky <= 1; ++ky) {
        int sy = y + ky;
        if (sy < 0) sy = 0;
        if (sy >= height) sy = height - 1;
        for (int kx = -1; kx <= 1; ++kx) {
            int sx = x + kx;
            if (sx < 0) sx = 0;
            if (sx >= width) sx = width - 1;
            int idx = (sy * width + sx) * 3;
            unsigned char gray = d_in[idx];
            int weight_x = d_gx[(ky + 1) * 3 + (kx + 1)];
            int weight_y = d_gy[(ky + 1) * 3 + (kx + 1)];
            sum_x += weight_x * gray;
            sum_y += weight_y * gray;
        }
    }

    float magnitude = sqrtf((float)sum_x * sum_x + (float)sum_y * sum_y);
    unsigned char value = (unsigned char)(magnitude > 255.0f ? 255.0f : magnitude + 0.5f);
    int out_idx = (y * width + x) * 3;
    d_out[out_idx + 0] = value;
    d_out[out_idx + 1] = value;
    d_out[out_idx + 2] = value;
}

float gpu_sobel(const PPMImage* in, PPMImage* out) {
    static const int h_gx[9] = {
        -1, 0, 1,
        -2, 0, 2,
        -1, 0, 1
    };
    static const int h_gy[9] = {
        -1, -2, -1,
         0,  0,  0,
         1,  2,  1
    };

    int width = in->width;
    int height = in->height;
    size_t bytes = (size_t)width * height * 3;
    size_t kernel_bytes = 9 * sizeof(int);

    unsigned char *d_in = nullptr, *d_out = nullptr;
    int *d_gx = nullptr, *d_gy = nullptr;

    cudaMalloc((void**)&d_in, bytes);
    cudaMalloc((void**)&d_out, bytes);
    cudaMalloc((void**)&d_gx, kernel_bytes);
    cudaMalloc((void**)&d_gy, kernel_bytes);
    cudaMemcpy(d_in, in->data, bytes, cudaMemcpyHostToDevice);
    cudaMemcpy(d_gx, h_gx, kernel_bytes, cudaMemcpyHostToDevice);
    cudaMemcpy(d_gy, h_gy, kernel_bytes, cudaMemcpyHostToDevice);

    dim3 block(16,16);
    dim3 grid((width + block.x - 1)/block.x, (height + block.y - 1)/block.y);

    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);
    cudaEventRecord(start);

    sobel_kernel<<<grid, block>>>(d_in, d_out, d_gx, d_gy, width, height);
    cudaEventRecord(stop);
    cudaEventSynchronize(stop);
    float ms = 0.0f;
    cudaEventElapsedTime(&ms, start, stop);

    cudaMemcpy(out->data, d_out, bytes, cudaMemcpyDeviceToHost);

    cudaFree(d_in);
    cudaFree(d_out);
    cudaFree(d_gx);
    cudaFree(d_gy);
    cudaEventDestroy(start);
    cudaEventDestroy(stop);
    return ms;
}

int main(int argc, char** argv) {
    const char* input = "data/input.ppm";
    if (argc >= 2) input = argv[1];

    PPMImage* img = load_ppm(input);
    if (!img) {
        std::cerr << "Failed to load image: " << input << std::endl;
        return 1;
    }

    PPMImage cpu_gray;
    cpu_gray.width = img->width;
    cpu_gray.height = img->height;
    cpu_gray.maxval = img->maxval;
    cpu_gray.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    auto t0 = std::chrono::high_resolution_clock::now();
    cpu_grayscale(img, &cpu_gray);
    auto t1 = std::chrono::high_resolution_clock::now();
    double cpu_gray_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    save_ppm("results/cpu_output.ppm", &cpu_gray);

    PPMImage gpu_gray;
    gpu_gray.width = img->width;
    gpu_gray.height = img->height;
    gpu_gray.maxval = img->maxval;
    gpu_gray.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    float gpu_gray_ms = gpu_grayscale(img, &gpu_gray);
    save_ppm("results/gpu_output.ppm", &gpu_gray);

    PPMImage cpu_sobel_out;
    cpu_sobel_out.width = img->width;
    cpu_sobel_out.height = img->height;
    cpu_sobel_out.maxval = img->maxval;
    cpu_sobel_out.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    t0 = std::chrono::high_resolution_clock::now();
    cpu_sobel(&cpu_gray, &cpu_sobel_out);
    t1 = std::chrono::high_resolution_clock::now();
    double cpu_sobel_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    save_ppm("results/cpu_sobel.ppm", &cpu_sobel_out);

    PPMImage gpu_sobel_out;
    gpu_sobel_out.width = img->width;
    gpu_sobel_out.height = img->height;
    gpu_sobel_out.maxval = img->maxval;
    gpu_sobel_out.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    float gpu_sobel_ms = gpu_sobel(&gpu_gray, &gpu_sobel_out);
    save_ppm("results/gpu_sobel.ppm", &gpu_sobel_out);

    std::cout << "Image: " << img->width << "x" << img->height << "\n";
    std::cout << "CPU grayscale time: " << cpu_gray_ms << " ms\n";
    std::cout << "CPU Sobel time: " << cpu_sobel_ms << " ms\n";
    std::cout << "GPU grayscale time: " << gpu_gray_ms << " ms\n";
    std::cout << "GPU Sobel time: " << gpu_sobel_ms << " ms\n";
    if (gpu_gray_ms > 0.0f) {
        std::cout << "Grayscale speedup (CPU/GPU): " << (cpu_gray_ms / gpu_gray_ms) << "x\n";
    }
    if (gpu_sobel_ms > 0.0f) {
        std::cout << "Sobel speedup (CPU/GPU): " << (cpu_sobel_ms / gpu_sobel_ms) << "x\n";
    }

    free_ppm(img);
    free(cpu_gray.data);
    free(cpu_sobel_out.data);
    free(gpu_gray.data);
    free(gpu_sobel_out.data);
    return 0;
}
