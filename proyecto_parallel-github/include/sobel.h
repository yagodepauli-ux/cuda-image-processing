#ifndef SOBEL_H
#define SOBEL_H

#include "ppm.h"

// Apply Sobel edge detection to a grayscale image.
void cpu_sobel(const PPMImage* in, PPMImage* out);

#endif // SOBEL_H
