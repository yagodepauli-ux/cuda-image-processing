#include "../include/sobel.h"
#include <cmath>

void cpu_sobel(const PPMImage* in, PPMImage* out) {
    static const int gx[9] = {
        -1, 0, 1,
        -2, 0, 2,
        -1, 0, 1
    };
    static const int gy[9] = {
        -1, -2, -1,
         0,  0,  0,
         1,  2,  1
    };

    int width = in->width;
    int height = in->height;
    for (int y = 0; y < height; ++y) {
        for (int x = 0; x < width; ++x) {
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
                    unsigned char gray = in->data[idx];
                    int weight_x = gx[(ky + 1) * 3 + (kx + 1)];
                    int weight_y = gy[(ky + 1) * 3 + (kx + 1)];
                    sum_x += weight_x * gray;
                    sum_y += weight_y * gray;
                }
            }
            float magnitude = std::sqrt((float)sum_x * sum_x + (float)sum_y * sum_y);
            unsigned char value = (unsigned char)(magnitude > 255.0f ? 255.0f : magnitude + 0.5f);
            int out_idx = (y * width + x) * 3;
            out->data[out_idx + 0] = value;
            out->data[out_idx + 1] = value;
            out->data[out_idx + 2] = value;
        }
    }
}
