#include <iostream>
#include <chrono>
#include "../include/ppm.h"
#include "../include/grayscale.h"
#include "../include/sobel.h"

int main(int argc, char** argv) {
    const char* input = "data/input.ppm";
    if (argc >= 2) input = argv[1];

    PPMImage* img = load_ppm(input);
    if (!img) {
        std::cerr << "Failed to load image: " << input << std::endl;
        return 1;
    }

    PPMImage gray_out;
    gray_out.width = img->width;
    gray_out.height = img->height;
    gray_out.maxval = img->maxval;
    gray_out.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    auto t0 = std::chrono::high_resolution_clock::now();
    cpu_grayscale(img, &gray_out);
    auto t1 = std::chrono::high_resolution_clock::now();
    double cpu_gray_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    save_ppm("results/cpu_output.ppm", &gray_out);

    PPMImage sobel_out;
    sobel_out.width = img->width;
    sobel_out.height = img->height;
    sobel_out.maxval = img->maxval;
    sobel_out.data = (unsigned char*)malloc((size_t)img->width * img->height * 3);

    t0 = std::chrono::high_resolution_clock::now();
    cpu_sobel(&gray_out, &sobel_out);
    t1 = std::chrono::high_resolution_clock::now();
    double cpu_sobel_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    save_ppm("results/cpu_sobel.ppm", &sobel_out);

    std::cout << "CPU grayscale time: " << cpu_gray_ms << " ms\n";
    std::cout << "CPU Sobel time: " << cpu_sobel_ms << " ms\n";

    free_ppm(img);
    free(gray_out.data);
    free(sobel_out.data);
    return 0;
}
