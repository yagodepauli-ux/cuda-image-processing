# CUDA Image Filtering Project

A student CUDA project for a parallel programming course. It reads a PPM image, converts it to grayscale, and then applies Sobel edge detection on both CPU and GPU.

What this repo does:
- load/save PPM images (P3/P6)
- CPU grayscale conversion
- CUDA grayscale conversion
- CPU Sobel edge detection
- CUDA Sobel edge detection
- timing and speedup reporting

## Build and run

### Local CPU-only build
This is useful if your local machine does not have `nvcc`.

```bash
make cpu
./bin/conv_cpu data/input.ppm
```

### CUDA build
Use this when `nvcc` is available, for example in a Colab GPU runtime.

```bash
make
./bin/conv data/input.ppm
```

### Direct compile commands
If you prefer to compile manually:

```bash
nvcc -O2 -Iinclude src/main.cu src/grayscale.cpp src/sobel.cpp src/ppm.cpp -o conv

c++ -O2 -Iinclude -std=c++11 src/main_cpu.cpp src/grayscale.cpp src/sobel.cpp src/ppm.cpp -o conv_cpu
```

## Output files

The program writes the following files into `results/`:
- `cpu_output.ppm`
- `gpu_output.ppm`
- `cpu_sobel.ppm`
- `gpu_sobel.ppm`

## Running on Google Colab with GPU

1. Open Colab and set Runtime → Change runtime type → Hardware accelerator → GPU.
2. Clone the repo or upload your project files.
3. Verify the GPU and `nvcc`:

```python
!nvidia-smi
!nvcc --version
```

4. Compile the CUDA binary:

```python
!nvcc -O2 -Iinclude src/main.cu src/grayscale.cpp src/sobel.cpp src/ppm.cpp -o conv
```

5. Run it:

```python
!mkdir -p results
!./conv data/input.ppm
```

6. Use the Colab file browser to inspect or download images.

## Main benchmark results

Final benchmark on Tesla T4 with a 4096×4096 image:

- CPU grayscale: `66.0754 ms`
- GPU grayscale: `0.90208 ms`
- Grayscale speedup: `73.25x`
- CPU Sobel: `602.817 ms`
- GPU Sobel: `1.24627 ms`
- Sobel speedup: `483.70x`

## Notes

This is a straightforward student submission, not a production CUDA framework. The implementation keeps the logic simple and the documentation practical for a course report.
