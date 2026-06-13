#ifndef GRAYSCALE_H
#define GRAYSCALE_H

#include "ppm.h"

// Convert RGB input to grayscale RGB output (same layout)
void cpu_grayscale(const PPMImage* in, PPMImage* out);

#endif // GRAYSCALE_H
