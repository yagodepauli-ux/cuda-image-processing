#include "ppm.h"
#include <fstream>
#include <string>
#include <cstdlib>

PPMImage* load_ppm(const char* path) {
    std::ifstream ifs(path, std::ios::binary);
    if (!ifs) return nullptr;

    std::string magic;
    ifs >> magic;
    if (magic != "P6" && magic != "P3") return nullptr;

    // skip comments
    char ch;
    ifs.get(ch);
    while (ifs.peek() == '#') {
        std::string line;
        std::getline(ifs, line);
    }

    int width, height, maxval;
    ifs >> width >> height >> maxval;
    ifs.get(ch); // consume single whitespace/newline after header

    PPMImage* img = (PPMImage*)malloc(sizeof(PPMImage));
    img->width = width;
    img->height = height;
    img->maxval = maxval;
    size_t pixels = (size_t)width * height;
    img->data = (unsigned char*)malloc(pixels * 3);

    if (magic == "P6") {
        ifs.read((char*)img->data, pixels * 3);
    } else { // P3 ASCII
        for (size_t i = 0; i < pixels * 3; ++i) {
            int v;
            ifs >> v;
            img->data[i] = (unsigned char)v;
        }
    }

    return img;
}

int save_ppm(const char* path, const PPMImage* img) {
    std::ofstream ofs(path, std::ios::binary);
    if (!ofs) return -1;
    ofs << "P6\n" << img->width << " " << img->height << "\n" << img->maxval << "\n";
    ofs.write((const char*)img->data, (size_t)img->width * img->height * 3);
    return 0;
}

void free_ppm(PPMImage* img) {
    if (!img) return;
    free(img->data);
    free(img);
}
