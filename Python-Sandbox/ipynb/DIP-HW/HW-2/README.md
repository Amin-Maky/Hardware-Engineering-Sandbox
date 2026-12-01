# Digital Image Processing — Homework 2

This folder contains the implementation and analysis for **Homework 2** of the Digital Image Processing (DIP) course, focusing on grayscale image loading, linear intensity transformations, spatial resolution (sampling), intensity quantization, and image arithmetic using **OpenCV**, **NumPy**, and **Matplotlib**.

> **Note:** Detailed explanations and answers to the theoretical questions inside [`EX02.ipynb`](EX02.ipynb) are written in Persian.

---

## Directory Structure

```text
HW-2/
├── EX02.ipynb       # Main Jupyter notebook with code, outputs, and analysis
├── HW2.pdf          # Original assignment specification (Persian)
├── Pic/             # Input test images (cameraman.tif, lena.bmp, barbara.bmp, fruit.jpg)
├── assets/          # Exported preview figures used in this README
└── README.md
```

---

## Topics & Results

### 1. Grayscale Loading & Basic Image Statistics
Loads `cameraman.tif`, `lena.bmp`, and `barbara.bmp` directly in grayscale (`cv2.IMREAD_GRAYSCALE`), loads `fruit.jpg` in BGR and converts it via `cv2.cvtColor(..., cv2.COLOR_BGR2GRAY)`, validates all paths, and reports basic statistics:

| Image | Shape `(H, W)` | Dtype | Min | Max | Mean |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Cameraman | `(256, 256)` | `uint8` | `7` | `253` | `118.72` |
| Lena | `(512, 512)` | `uint8` | `34` | `247` | `125.16` |
| Barbara | `(512, 512)` | `uint8` | `7` | `250` | `126.59` |
| Fruit (Gray) | `(321, 377)` | `uint8` | `0` | `254` | `79.87` |

Converting `fruit.jpg` to grayscale standardizes channel structure across all images, isolates luminance ($I(x, y)$) for point and arithmetic operations, and avoids channel-ratio color distortion.

![Loaded Grayscale Images](assets/q1_grayscale_images.png)

---

### 2. Brightness & Contrast Adjustment
Applies the linear point transformation $g(x, y) = a \cdot f(x, y) + b$ to `Cameraman` with four parameter settings:
- **Brightness shift:** $(a=1.0, b=+50)$ and $(a=1.0, b=-50)$ — shifts the histogram and mean intensity.
- **Contrast scaling:** $(a=1.5, b=0)$ and $(a=0.5, b=0)$ — stretches or compresses intensity spread (standard deviation).

The notebook also discusses how excessive brightness or contrast leads to **clipping/saturation** and loss of detail in highlights and shadows.

![Brightness and Contrast Adjustments](assets/q2_brightness_contrast.png)

---

### 3. Spatial Resolution (Downsampling)
Downsamples `Barbara` (`512×512`) to `1/2`, `1/4`, and `1/8` of its original dimensions using `cv2.INTER_LINEAR`, then upsamples back to `512×512` using `cv2.INTER_NEAREST` to highlight aliasing, pixelation, and irreversible high-frequency detail loss:

| Scale | Shape `(H, W)` | Total Pixels |
| :--- | :---: | :---: |
| Original | `(512, 512)` | `262,144` |
| `1/2` (50%) | `(256, 256)` | `65,536` |
| `1/4` (25%) | `(128, 128)` | `16,384` |
| `1/8` (12.5%) | `(64, 64)` | `4,096` |

![Spatial Resolution Comparison](assets/q3_spatial_resolution.png)

---

### 4. Intensity Quantization
Implements uniform intensity quantization on `Cameraman`, reducing the image from **256** levels down to **16**, **4**, and **2** levels while reporting the actual unique intensity count. This illustrates **false contouring (posterization)** in smooth-gradient regions such as the sky.

![Intensity Quantization](assets/q4_intensity_quantization.png)

---

### 5. Image Arithmetic Operations
Resizes `Cameraman` (`256×256`) to match `Lena` (`512×512`) and compares:
- **Addition:** Clipped saturation arithmetic (`cv2.add`) vs. unclipped `uint8` modulo-256 overflow (`I1 + I2`).
- **Subtraction:** Non-commutative clipped subtraction (`I1 - I2` vs. `I2 - I1`) and symmetric absolute difference (`cv2.absdiff`).
- **Averaging:** `(I1 + I2) / 2` computed in `float32`, preventing saturation.

![Image Arithmetic Operations](assets/q5_arithmetic_operations.png)

---

## Requirements & Usage

Install the required Python packages:

```bash
pip install opencv-python numpy matplotlib jupyter
```

Launch and run the notebook from this directory:

```bash
jupyter notebook EX02.ipynb
```

