# Digital Image Processing — Homework 6
## Color Spaces, Color Edge Detection & 2D Haar Wavelet Transform

This directory contains the implementations, visual experiments, quantitative comparisons, and theoretical analysis for **Assignment 6** of the Digital Image Processing course, covering **color space decomposition** (RGB, HSV, YUV), **vector vs. scalar color edge detection** (Di Zenzo gradient), and **wavelet-based edge extraction** using the 1-level 2D Haar Discrete Wavelet Transform (`PyWavelets`).

All experiments use a fixed random seed (`SEED = 42`) and `float32` computation, with reconstructed outputs clipped to `[0, 255]` and converted to `uint8` for display.

---

## Directory Structure

```text
HW-6/
├── EX06.ipynb       # Main Jupyter Notebook (implementations, plots, metrics & analysis)
├── HW6.pdf          # Assignment specification
├── Pic/             # Input images (lena.jpg, boat.png)
├── assets/          # Extracted figures referenced in this README
└── README.md
```

### Input Images
| Image | File | Mode | Shape | Dtype (Processing) |
| :--- | :--- | :---: | :---: | :---: |
| `lena` | `Pic/lena.jpg` | Color (BGR $\rightarrow$ RGB) | `(256, 256, 3)` | `float32` (`[0.0, 255.0]`) |
| `boat` | `Pic/boat.png` | Grayscale | `(512, 512)` | `float32` |

![Original Input Images](assets/01_original_images.png)

---

## Part 1: Color Spaces & Color Edge Detection

### 1. Color Space Decomposition: RGB, HSV & YUV (`lena.jpg`)
Loaded `lena.jpg` (converted from OpenCV BGR to RGB), transformed it into **HSV** and **YUV** color spaces via `cv2.cvtColor`, and analyzed all 9 channels individually:

- **RGB Space:**
  - **R** dominates the warm skin/hat tones (Mean `180.53`, Std `49.17`, Range `[48, 255]`).
  - **G** captures strong mid-tone structural contrast (Mean `98.81`, Std `52.20`).
  - **B** has the lowest dynamic variation (Mean `105.88`, Std `34.20`).
- **HSV Space** *(OpenCV range: $H \in [0, 179]$)*:
  - **H (Hue):** Encodes dominant chromatic angle (`[0, 179]`, Mean `93.52`, Std `82.32`), wrapping around red near `0` and `179`.
  - **S (Saturation):** Measures color purity (Mean `132.65`), brighter in vivid colored regions and darker in near-neutral areas.
  - **V (Value):** Tracks brightness as $\max(R, G, B)$ (Mean `180.62`, Std `49.10`), closely resembling the bright red channel in this image.
- **YUV Space:**
  - **Y (Luminance):** Concentrates structural detail and perceived intensity (Mean `124.05`, Std `47.67`).
  - **U (Blue Chrominance):** Narrow dynamic spread around neutral (Range `[88, 150]`, Std `11.34`).
  - **V (Red Chrominance):** Shifted above neutral due to warm reddish tones (Range `[138, 214]`, Mean `177.54`, Std `15.07`).

![Color Space Decomposition of lena.jpg](assets/02_q1_color_spaces_rgb_hsv_yuv.png)

---

### 2. Color Edge Detection: Di Zenzo Vector Gradient vs. Scalar Methods (`lena.jpg`)
Implemented **Di Zenzo's vector gradient** simultaneously across all three RGB channels by computing the structure tensor components $g_{xx}$, $g_{yy}$, and $g_{xy}$, the direction of maximum rate of change $\theta$, and the normalized vector edge magnitude $F_\theta / \sqrt{3}$:

$$\theta(x, y) = \frac{1}{2}\arctan\!\left(\frac{2g_{xy}}{g_{xx} - g_{yy}}\right), \qquad F_\theta(x, y) = \sqrt{\frac{1}{2}\left[(g_{xx} + g_{yy}) + (g_{xx} - g_{yy})\cos 2\theta + 2g_{xy}\sin 2\theta\right]}$$

Compared against scalar Sobel edge detection on the grayscale image, individual R/G/B channels, and the per-channel mean $\text{Mean}(|\nabla R|, |\nabla G|, |\nabla B|)$:

| Method | Mean | Std | Max | Edge Pixels (`> 20`) |
| :--- | :---: | :---: | :---: | :---: |
| Scalar Sobel — R Channel | `16.59` | `22.64` | `189.27` | `24.92%` |
| Scalar Sobel — G Channel | `18.03` | `24.52` | `215.45` | `27.27%` |
| Scalar Sobel — B Channel | `14.82` | `19.95` | `175.41` | `21.15%` |
| Per-Channel Mean (`Mean(\|\nabla R\|, \|\nabla G\|, \|\nabla B\|)`) | `16.48` | `21.89` | `191.73` | `24.47%` |

- **Vector vs. Grayscale Difference:** Mean `|Vector - Grayscale| = 1.13` (Max `19.95`) — vector edge detection captures isoluminant chromatic transitions that grayscale conversion attenuates or misses.
- **Vector vs. Per-Channel Mean Difference:** Mean `|Vector - Per-Channel Mean| = 0.50` (Max `8.72`) — vector gradients properly account for gradient orientation coupling across channels rather than summing scalar magnitudes independently.

![Vector vs Scalar Color Edge Detection](assets/03_q2_color_edge_vector_vs_scalar.png)

---

## Part 2: 2D Haar Wavelet Edge Extraction (`boat.png`)

### (a) 1-Level 2D Haar DWT Subbands
Applied a 1-level 2D Haar decomposition (`pywt.dwt2(img, 'haar')`) to the `512×512` grayscale `boat.png`, producing four `256×256` subbands:

- **`cA` (Approximation — LL):** Low-frequency coarse version of the image (Mean `259.42`, Std `91.40`).
- **`cH` (Horizontal Details — LH):** Captures horizontal edge transitions.
- **`cV` (Vertical Details — HL):** Captures vertical edge transitions (e.g., boat masts and rigging; Std `15.40`).
- **`cD` (Diagonal Details — HH):** Captures diagonal structures and fine corner textures.

![1-Level 2D Haar Wavelet Decomposition](assets/04_p2_haar_wavelet_subbands.png)

---

### (b) Edge Reconstruction with Zeroed Approximation (`cA = 0`)
Zeroed out `cA` and reconstructed the image solely from `(cH, cV, cD)` via `pywt.idwt2`:

- **Raw `idwt2(cA = 0)` Statistics:** Range `[-129.50, 129.25]`, Mean `0.0000`, with **`49.98%`** negative pixels.
- **Display Strategy:**
  - Direct clipping to `[0, 255]` (`Mean = 2.87`) discards half of the edge transitions (all negative polarity responses).
  - Taking the absolute magnitude `|idwt2|` before clipping (`Mean = 5.74`) preserves both rising and falling intensity edges cleanly.

![Wavelet Edge Reconstruction](assets/05_p2_wavelet_edge_reconstruction.png)

---

### (c) Haar Wavelet (`cA = 0`) vs. Sobel Edge Detection
Compared the detail-only Haar wavelet reconstruction against the Sobel gradient magnitude on `boat.png`:

- **Mean Intensity Response:** Haar clipped `2.87` | Haar `|idwt2|` `5.74` | Sobel `60.99`.
- **Pearson Correlation (with scaled Sobel):**
  - `|idwt2(cA = 0)|` vs. Sobel: **`0.6648`**
  - Clipped `idwt2(cA = 0)` vs. Sobel: **`0.4188`**
- **Key Comparison:** Both highlight the same structural contours (masts, hull, skyline), while Sobel produces smoother, thicker, higher-contrast edges via its `3×3` weighted smoothing-differentiation kernels. In contrast, the 1-level `2×2` Haar wavelet yields sharper, thinner, signed high-frequency responses that are more localized and sensitive to fine texture.

![Haar Wavelet vs Sobel Edge Detection](assets/06_p2_wavelet_vs_sobel.png)

---

## Key Theoretical Takeaways

1. **Why Separating Luminance from Color Is Useful (e.g., `Y` in YUV or `V` in HSV):**
   - **Perceptual Decoupling & Enhancement:** Contrast stretching, histogram equalization, or sharpening can be applied solely to the luminance channel (`Y` or `V`) without introducing hue shifts or color distortion.
   - **Compression Efficiency:** The human visual system (HVS) is far more sensitive to luminance detail than chrominance detail, enabling chroma subsampling (e.g., 4:2:0 in JPEG/MPEG) with minimal perceived quality loss.
   - **Robustness to Illumination Changes:** In HSV, isolating `H` and `S` from `V` simplifies color-based segmentation and object tracking under varying lighting conditions.

2. **Why Wavelet Detail Subbands Capture Image Edges:**
   - In the 2D DWT, detail subbands (`cH`, `cV`, `cD`) are generated by applying **high-pass difference filters** along the vertical, horizontal, or both axes (for Haar, adjacent pixel differences).
   - Smooth, uniform regions have near-zero differences and produce coefficients close to zero, whereas sharp intensity discontinuities (edges) produce large positive or negative responses localized in both space and orientation.

---

## Requirements & Usage

Install dependencies:

```bash
pip install opencv-python numpy matplotlib PyWavelets jupyter
```

Run the notebook from inside the `HW-6/` directory:

```bash
jupyter notebook EX06.ipynb
```
