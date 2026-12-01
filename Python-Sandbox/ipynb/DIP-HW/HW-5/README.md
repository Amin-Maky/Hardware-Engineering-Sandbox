# Digital Image Processing — Homework 5
## Image Restoration (Spatial & Frequency Domain)

This directory contains the implementations, experiments, quantitative PSNR evaluation, and theoretical analysis for **Assignment 5** of the Digital Image Processing course, focused on **image restoration** under Gaussian, impulse (salt-and-pepper), periodic (sinusoidal), and atmospheric turbulence degradations.

All spatial filters are implemented **from scratch in NumPy** and verified against OpenCV (`Max Abs Error = 0`), with a fixed random seed (`np.random.seed(42)`) for full reproducibility.

---

## Directory Structure

```text
HW-5/
├── EX05.ipynb       # Main Jupyter Notebook (implementations, plots, PSNR table & analysis)
├── HW5.pdf          # Assignment specification
├── Pic/             # Input grayscale images (boat.png, lena.jpg)
├── assets/          # Extracted figures referenced in this README
└── README.md
```

### Input Images
| Image | File | Shape `(H, W)` | Dtype (Processing) | Intensity Range |
| :--- | :--- | :---: | :---: | :---: |
| `boat` | `Pic/boat.png` | `(512, 512)` | `float32` | `[0.0, 255.0]` |
| `lena` | `Pic/lena.jpg` | `(256, 256)` | `float32` | `[16.0, 247.0]` |

![Original Input Images](assets/01_original_images.png)

---

## Topics & Key Results

### 1. Gaussian Noise & Averaging Filter (`boat.png`)
Added zero-mean Gaussian noise ($\mu = 0, \sigma = 20$) to `boat.png` and restored it using custom `3×3` and `5×5` spatial averaging filters implemented from scratch:

- **Validation vs. `cv2.blur`:** Exact match (`Max Abs Error = 0.000000` for both `3×3` and `5×5`).
- **Result:** The `3×3` filter raises PSNR from **22.18 dB** to **27.49 dB**, whereas the `5×5` filter drops to **25.75 dB** because the wider window over-blurs edges and fine details more than it reduces noise.

![Gaussian Noise and Averaging Filter Results](assets/02_q1_gaussian_averaging.png)

---

### 2. Salt & Pepper Noise & Iterative Median Filter (`boat.png`)
Corrupted `boat.png` with 20% impulse noise ($p_{\text{pepper}} = 0.1$, $p_{\text{salt}} = 0.1$) and applied a scratch-implemented `3×3` median filter iteratively (1 to 5 passes):

- **Validation vs. `cv2.medianBlur` (`3×3`, 1 pass):** Exact match (`Max Abs Error = 0`).
- **Iterative Effect:**
  - Noisy: **12.44 dB**
  - 1 pass: **27.18 dB**
  - 2 passes: **28.48 dB** *(peak — removes remaining clustered impulses)*
  - 3–5 passes: **28.11 → 27.79 → 27.56 dB** *(further passes gradually erode fine textures and thin edges)*

![Salt and Pepper Noise and Iterative Median Filter](assets/03_q2_salt_pepper_median.png)

---

### 3. Periodic (Sinusoidal) Noise & Butterworth Notch Reject Filter (`lena.jpg`)
Added sinusoidal noise ($A = 35$, spatial frequency $(u_0, v_0) = (30, 25)$) to `lena.jpg`, automatically detected the symmetric frequency spikes outside the DC neighborhood, and removed them with a **Butterworth Notch Reject** filter ($D_0 = 6, n = 2$):

- **Spectrum Center (DC):** `(128, 128)`
- **Detected Spike Offset:** $(u_k, v_k) = (-30, -25)$ → symmetric peaks at `(98, 103)` and `(158, 153)`
- **Restoration Gain:** PSNR improves dramatically from **20.26 dB** to **41.27 dB** (**+21.01 dB**), eliminating periodic stripes with negligible impact on image sharpness.

![Sinusoidal Noise and Butterworth Notch Reject](assets/04_q3_sinusoidal_notch_reject.png)

---

### 4. Atmospheric Turbulence Degradation: Inverse vs. Wiener Filtering (`lena.jpg`)
Degraded `lena.jpg` with the atmospheric turbulence transfer function:

$$H(u, v) = \exp\!\left(-k\left[(u - M/2)^2 + (v - N/2)^2\right]^{5/6}\right), \quad k = 0.0025$$

followed by small additive Gaussian noise ($\sigma = 2.0$), then compared three frequency-domain restoration methods:

1. **Direct Inverse Filter (Unrestricted):** Fails catastrophically (**5.45 dB** vs. **26.01 dB** degraded) because dividing by near-zero high-frequency values of $H(u, v)$ massively amplifies the noise term $\frac{N(u, v)}{H(u, v)}$.
2. **Radially Limited Inverse Filter:** Multiplies the inverse filter by a 10th-order Butterworth LPF; sweeping $D_0 \in \{20, 30, 35, 40, 45, 50, 60, 70, 85\}$ reaches an optimal **29.46 dB** at $D_0 = 60$.
3. **Wiener Filter:** Uses $H_W(u, v) = \frac{H^*(u, v)}{|H(u, v)|^2 + K}$ to smoothly damp noise amplification; sweeping $K \in [0.0005, 0.1]$ yields **29.34 dB** at $K = 0.01$ with greater stability across parameter choices.

![Atmospheric Turbulence Restoration Comparison](assets/05_q4_turbulence_restoration.png)

![Parameter Sensitivity Curves for D0 and K](assets/06_q4_parameter_sensitivity.png)

---

## Overall PSNR Summary

| Question | Image | Method / State | PSNR (dB) |
| :---: | :---: | :--- | :---: |
| Q1 | `boat.png` | Noisy (Gaussian, $\sigma = 20$) | **22.18** |
| Q1 | `boat.png` | Averaging Filter (`3×3`) | **27.49** |
| Q1 | `boat.png` | Averaging Filter (`5×5`) | **25.75** |
| Q2 | `boat.png` | Noisy (Salt & Pepper, `0.1 / 0.1`) | **12.44** |
| Q2 | `boat.png` | Median Filter `3×3` (1 pass) | **27.18** |
| Q2 | `boat.png` | Median Filter `3×3` (2 passes) | **28.48** |
| Q2 | `boat.png` | Median Filter `3×3` (3 passes) | **28.11** |
| Q3 | `lena.jpg` | Noisy (Sinusoidal, $A = 35$) | **20.26** |
| Q3 | `lena.jpg` | Butterworth Notch Reject ($D_0 = 6, n = 2$) | **41.27** |
| Q4 | `lena.jpg` | Degraded (Turbulence $k = 0.0025$ + Noise $\sigma = 2.0$) | **26.01** |
| Q4 | `lena.jpg` | Direct Inverse Filter (Unrestricted) | **5.45** |
| Q4 | `lena.jpg` | Radially Limited Inverse ($D_0 = 60$) | **29.46** |
| Q4 | `lena.jpg` | Wiener Filter ($K = 0.01$) | **29.34** |

---

## Key Theoretical Takeaways

1. **Median vs. Averaging on Salt & Pepper Noise:** Impulse outliers (`0` or `255`) severely skew arithmetic means and get smeared across neighboring pixels while blurring edges. The non-linear median filter sorts window intensities so extreme values sit at the ends and are discarded, cleanly removing impulses while preserving sharp edges.
2. **Direct Inverse vs. Wiener Filtering under Noise:** Since $\hat{F}(u, v) = F(u, v) + \frac{N(u, v)}{H(u, v)}$, any frequency where $|H(u, v)| \to 0$ blows up additive noise. The Wiener filter adds a regularization term $K$ in the denominator ($\frac{H^*}{|H|^2 + K}$), acting like an inverse filter where $|H|^2 \gg K$ and smoothly attenuating frequencies where $|H|^2 \ll K$.

---

## Requirements & Usage

Install dependencies:

```bash
pip install opencv-python numpy matplotlib jupyter
```

Run the notebook from inside the `HW-5/` directory:

```bash
jupyter notebook EX05.ipynb
```
