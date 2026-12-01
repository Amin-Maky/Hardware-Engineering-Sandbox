# Digital Image Processing — Homework 3 (Spatial Domain Enhancement)

This folder contains the implementation and analysis for **Homework 3** of the Digital Image Processing (DIP) course, covering **Image Enhancement in the Spatial Domain** from scratch using **NumPy**, **OpenCV**, and **Matplotlib**.

> **Note:** Detailed explanations and answers to the theoretical questions inside [`EX03.ipynb`](EX03.ipynb) are written in Persian.

---

## Directory Structure

```text
HW-3/
├── EX03.ipynb       # Main Jupyter notebook with code, outputs, and analysis
├── HW3.pdf          # Original assignment specification (Persian)
├── Pic/             # Input grayscale test images (img1–img7)
├── assets/          # Exported preview figures used in this README
└── README.md
```

---

## Input Dataset Overview

All 7 test images are loaded in grayscale (`cv2.IMREAD_GRAYSCALE`, `uint8`):

| Image | Shape `(H, W)` | Min | Max | Mean |
| :--- | :---: | :---: | :---: | :---: |
| `img1` | `(278, 182)` | `0` | `255` | `50.07` |
| `img2` | `(486, 640)` | `0` | `240` | `64.77` |
| `img3` | `(265, 397)` | `0` | `244` | `50.19` |
| `img4` | `(413, 521)` | `0` | `255` | `133.69` |
| `img5` | `(371, 493)` | `0` | `255` | `99.14` |
| `img6` | `(315, 318)` | `92` | `139` | `107.42` |
| `img7` | `(512, 512)` | `36` | `241` | `111.64` |

![Input Grayscale Images](assets/q0_input_images.png)

---

## Topics & Key Results

### 1. Basic Gray-Level Transformations
Implements point-wise intensity transformations in NumPy and compares before/after images, histograms, means, and standard deviations:
- **Negative & Log** on `img1`
- **Identity & $n$-th Root** ($n \in \{2, 4, 6, 10\}$) on dark `img3` — expands dark intensities and reveals shadowed details
- **Inverse Log & $n$-th Power** ($n \in \{2, 4, 6, 10\}$) on bright `img4` — expands high intensities and darkens washed-out regions
- **Reverse-case experiment:** verifies that applying Power ($n=4$) to dark `img3` crushes detail (Mean `50.19 → 7.49`) and Root ($n=4$) to bright `img4` washes out the image (Mean `133.69 → 211.43`).

![Root n=4 Transformation on img3](assets/q1_root_n4_img3.png)
![Power n=4 Transformation on img4](assets/q1_power_n4_img4.png)

---

### 2. Contrast Stretching & Gray-Level Slicing
- **Piecewise-Linear Contrast Stretching (`img6`):** Because `img6` has a narrow intensity span (`[92, 139]`, Std `11.27`), stretching with the assignment breakpoints `(96, 32)` & `(160, 224)` raises Std to `32.50`, while custom breakpoints `(92, 0)` & `(140, 255)` stretch across the full dynamic range and raise Std to `59.76`.
- **Gray-Level Slicing (`img1`, range `[150, 255]`):** Compares binary-style highlighting (background set to `0`) against background-preserving slicing.

![Contrast Stretching on img6](assets/q2_contrast_stretching_img6.png)
![Gray-Level Slicing on img1](assets/q2_gray_level_slicing_img1.png)

---

### 3. Histogram Calculation from Scratch & Classification
Compares a pure-Python `for`-loop histogram against a vectorized NumPy implementation (validated against `cv2.calcHist` with exact match):
- **For-Loop:** `0.01301 s` | **Vectorized:** `0.00016 s` (**80.93× speedup**)

Mean and standard deviation computed directly from the normalized histogram (PDF) match `np.mean` and `np.std`:

| Image | Mean | Std | Classification |
| :--- | :---: | :---: | :--- |
| `img1` | `50.07` | `60.45` | Dark, High-Contrast |
| `img3` | `50.19` | `51.86` | Dark, High-Contrast |
| `img4` | `133.69` | `60.19` | Medium, High-Contrast |
| `img6` | `107.42` | `11.27` | Medium, Low-Contrast |

![Normalized Histograms](assets/q3_normalized_histograms.png)

---

### 4. Global Histogram Equalization
Implements global histogram equalization from scratch using $s_k = \text{round}((L - 1) \cdot \text{CDF}(r_k))$ on `img1`, `img3`, `img4`, and `img6`:
- Compared against `cv2.equalizeHist` (differences arise from OpenCV's non-zero `CDF_min` offset normalization).
- Verified **idempotence**: re-applying equalization to the equalized output produced `0` changed pixels across all four images.

![Global Histogram Equalization on img6](assets/q4_hist_eq_img6.png)

---

### 5. Local Histogram Equalization vs. CLAHE
Implements sliding-window local histogram equalization (`5×5` kernel with `cv2.BORDER_REFLECT`) and benchmarks it against Global EQ and OpenCV's **CLAHE** (`clipLimit=2.0`, `tileGridSize=(8, 8)`) on `img3` and `img6`:

| Method (`img6`) | Execution Time | Std in Uniform Region `[0:50, 0:50]` |
| :--- | :---: | :---: |
| Original | — | `11.30` |
| Global EQ | `0.0002 s` | `69.87` |
| Local EQ (`5×5`) | `0.6853 s` | `62.61` *(noise amplification)* |
| CLAHE (`8×8`, `clipLimit=2.0`) | `0.0003 s` | `13.48` *(noise suppressed)* |

![Local Equalization vs CLAHE on img6](assets/q5_local_eq_vs_clahe_img6.png)

---

### Bonus: Histogram Matching & Bit-Plane Slicing
- **Histogram Matching:** Maps the intensity distribution of `img3` to match the reference histogram of `img7` via CDF matching.
- **Bit-Plane Slicing (`img7`):** Reconstructs the image using only the top 2, 3, and 4 Most Significant Bits (MSBs):

| Reconstructed Planes | MSE | PSNR | Storage Saved |
| :--- | :---: | :---: | :---: |
| Top 2 MSBs | `1342.36` | `16.85 dB` | `75.0%` |
| Top 3 MSBs | `292.58` | `23.47 dB` | `62.5%` |
| Top 4 MSBs | `78.81` | `29.17 dB` | `50.0%` |

![Histogram Matching](assets/bonus_histogram_matching.png)
![Bit-Plane Slicing on img7](assets/bonus_bit_plane_slicing.png)

---

## Requirements & Usage

```bash
pip install opencv-python numpy matplotlib jupyter
jupyter notebook EX03.ipynb
```