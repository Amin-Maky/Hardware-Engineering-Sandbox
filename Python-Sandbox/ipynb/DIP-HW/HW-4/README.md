# Digital Image Processing — Homework 4
## Image Enhancement in the Frequency Domain

This directory contains the implementation, experimental comparisons, and visual analysis for **Assignment 4** of the Digital Image Processing course, covering **2D Discrete Fourier Transform (DFT)** from scratch and **frequency-domain filtering & enhancement** techniques using **NumPy** and **OpenCV**.

---

## Directory Structure

```text
HW-4/
├── EX04.ipynb       # Main Jupyter Notebook (implementations, plots, and analysis)
├── HW4.pdf          # Assignment specification
├── Pic/             # Input test images (img-1.bmp, img-2.jpg, img-3.png)
├── assets/          # Extracted figures referenced in this README
└── README.md
```

### Input Images
- **`Pic/img-1.bmp` (Cameraman):** Loaded as 8-bit grayscale (`float32`, `256×256`).
- **`Pic/img-2.jpg` (F-16):** Loaded as grayscale and resized to `256×256` to align dimensions for DFT magnitude/phase experiments.
- **`Pic/img-3.png` (Lena):** Used for low-pass smoothing and High-Frequency Emphasis experiments.

---

## Topics & Key Results

### 1. 2D DFT from Scratch, Magnitude & Phase Analysis
Implemented matrix-based 2D DFT ($F = W_N f W_M$) and inverse 2D DFT (`dft2d`, `idft2d`) from scratch in NumPy and validated them against `np.fft.fft2` on `img-1` (Cameraman) and `img-2` (F-16):

- **Runtime (`256×256`, both images):** `0.0402 s` via separable matrix multiplication.
- **Validation vs. `np.fft.fft2`:** Max absolute error `3.4145e-02` (`img-1`) and `2.5000e-01` (`img-2`) on `float32` inputs.
- **Magnitude-Only vs. Phase-Only & Swapping:** Reconstructed images from magnitude only ($\phi = 0$), phase only ($|F| = 1$), and swapped spectra (`Mag(img1) + Phase(img2)` and `Mag(img2) + Phase(img1)`). Reconstructions consistently resemble the **phase-donor image**, confirming that **phase encodes spatial structure and edge locations**, whereas magnitude carries contrast/energy distribution.

![Original Images, Magnitude & Phase Spectra](assets/q1_dft_spectra.png)

![Magnitude and Phase Swap Reconstructions](assets/q1_phase_swap.png)

---

### 2. Frequency-Domain Low-Pass Filtering (LPF) & Spatial Equivalence
Applied zero-padding ($P = 2M, Q = 2N$) to prevent wraparound artifacts and evaluated **Ideal (ILPF)**, **Gaussian (GLPF)**, and **Butterworth (BLPF, $n \in \{1, 2, 4\}$)** low-pass filters on `img-3` (Lena) across cutoff frequencies $D_0 \in \{10, 30, 60, 120\}$ with PSNR evaluation:

- **ILPF vs. GLPF:** Sharp step cutoffs in ILPF produce pronounced **ringing artifacts** (spatial `sinc` oscillation), whereas GLPF produces smooth, ringing-free blurring because the inverse Fourier transform of a Gaussian is also a Gaussian.
- **BLPF:** Provides a smooth transition controlled by order $n$ (becoming sharper and exhibiting ringing as $n$ increases).
- **Frequency vs. Spatial Comparison ($D_0 = 30$, $\sigma = \frac{P}{2\pi D_0}$):** Compared frequency-domain GLPF against the inverse-transformed spatial kernel (`cv2.filter2D`) and `cv2.GaussianBlur` (`Max Diff = 114.0`, mainly localized at image boundaries due to zero-padding vs. OpenCV's default border reflection).

![Ideal LPF Results on Lena](assets/q2_ilpf_lena.png)

![Gaussian LPF Results on Lena](assets/q2_glpf_lena.png)

![Frequency GLPF vs Spatial Kernels](assets/q2_glpf_vs_spatial.png)

---

### 3. Frequency-Domain High-Pass Filtering (HPF) & Spatial Edge Detectors
Constructed **Ideal (IHPF)**, **Gaussian (GHPF)**, and **Butterworth (BHPF)** high-pass filters via $H_{\text{hp}}(u, v) = 1 - H_{\text{lp}}(u, v)$ on `img-1` (Cameraman) across $D_0 \in \{10, 30, 60, 120\}$:

- Removing the **DC component** $F(0, 0)$ zeroes out average background intensity, isolating edge transitions.
- Compared **Frequency GHPF ($D_0 = 30$)** with spatial **Laplacian** (2nd derivative, isotropic) and **Sobel Magnitude** (1st derivative, `3×3` kernel).

![Gaussian HPF Results on Cameraman](assets/q3_ghpf_cameraman.png)

![Frequency GHPF vs Spatial Laplacian and Sobel](assets/q3_ghpf_vs_laplacian_sobel.png)

---

### 4. Unsharp Masking & High-Boost Filtering
Implemented edge sharpening on `img-2` (F-16) using $g(x, y) = f(x, y) + k \cdot g_{\text{mask}}(x, y)$ where $g_{\text{mask}} = f - f_{\text{blur}}$, using frequency-domain GLPF ($D_0 = 50$) for **Unsharp Masking ($k = 1$)** and **High-Boost Filtering ($k = 2, 4$)**, and compared against a spatial `cv2.GaussianBlur` equivalent:

| Boost Factor ($k$) | Mode | Max Abs Diff (Freq vs. Spatial) | MSE |
| :---: | :--- | :---: | :---: |
| `1` | Unsharp Masking | 118.00 | 84.33 |
| `2` | High-Boost | 212.00 | 245.82 |
| `4` | High-Boost | 255.00 | 553.24 |

> Increasing $k$ progressively sharpens fine edges and textures, while also amplifying high-frequency noise and boundary discrepancies.

![Unsharp Masking and High-Boost on F-16](assets/q4_unsharp_highboost.png)

---

### 5. High-Frequency Emphasis (HFE) & Histogram Equalization
Implemented the High-Frequency Emphasis filter:

$$H_{\text{hfe}}(u, v) = a + b \cdot H_{\text{hp}}(u, v)$$

using a Gaussian HPF ($D_0 = 30$) on `img-1` (Cameraman) and `img-3` (Lena):

- **Baseline ($a = 0.5, b = 1.5$) + Histogram Equalization:** Keeping $a > 0$ preserves low-frequency illumination/tone instead of zeroing the DC component, while $b$ boosts edge details. Following HFE with `cv2.equalizeHist` redistributes the compressed dynamic range to maximize global contrast.
- **Parameter Grid Exploration:** Tested $(a, b) \in \{(0.1, 1.5), (0.5, 1.5), (1.0, 1.5), (0.5, 0.5), (0.5, 2.5)\}$ on Cameraman to demonstrate how $a$ controls low-frequency retention and $b$ controls edge emphasis.

![High-Frequency Emphasis and Histogram Equalization](assets/q5_hfe_histeq.png)

![Effect of Varying a and b in HFE](assets/q5_hfe_ab_grid.png)

---

### 6. Homomorphic Filtering
Implemented the full homomorphic filtering pipeline based on the illumination–reflectance model $f(x, y) = i(x, y)\cdot r(x, y)$ on `img-1` (Cameraman):

$$H(u, v) = (\gamma_H - \gamma_L)\left[1 - \exp\!\left(-c \frac{D^2(u, v)}{D_0^2}\right)\right] + \gamma_L$$

1. **Log Transform:** $\ln(1 + f)$ separates multiplicative illumination and reflectance into additive components.
2. **Frequency Filtering:** Applied padded DFT with $\gamma_L = 0.5$ (attenuates slow-varying illumination), $\gamma_H = 2.0$ (enhances high-frequency reflectance details), $D_0 = 40$, and $c = 1.0$.
3. **Artifact Mitigation & Exponential Recovery:** Clipped extreme `0.1%` / `99.9%` border padding outliers before applying `expm1` and normalizing to `[0, 255]`, simultaneously compressing dynamic range and boosting local contrast.

![Homomorphic Filtering on Cameraman](assets/q6_homomorphic_cameraman.png)

---

## Requirements & Usage

Install the required packages:

```bash
pip install opencv-python numpy matplotlib jupyter
```

Run the notebook from inside the `HW-4/` directory:

```bash
jupyter notebook EX04.ipynb
```
