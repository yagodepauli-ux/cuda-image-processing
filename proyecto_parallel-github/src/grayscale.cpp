#include "../include/grayscale.h"

void cpu_grayscale(const PPMImage* in, PPMImage* out) {
    int w = in->width;
    int h = in->height;
    size_t pixels = (size_t)w * h;
    for (size_t i = 0; i < pixels; ++i) {
        unsigned char r = in->data[3*i+0];
        unsigned char g = in->data[3*i+1];
        unsigned char b = in->data[3*i+2];
        unsigned char gray = (unsigned char)(0.299f * r + 0.587f * g + 0.114f * b);
        out->data[3*i+0] = gray;
        out->data[3*i+1] = gray;
        out->data[3*i+2] = gray;
    }
}
