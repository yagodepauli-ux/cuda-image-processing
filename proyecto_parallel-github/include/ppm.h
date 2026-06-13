#ifndef PPM_H
#define PPM_H

#include <stddef.h>

typedef struct {
    int width;
    int height;
    int maxval;
    unsigned char* data; // RGBRGB...
} PPMImage;

PPMImage* load_ppm(const char* path);
int save_ppm(const char* path, const PPMImage* img);
void free_ppm(PPMImage* img);

#endif // PPM_H
