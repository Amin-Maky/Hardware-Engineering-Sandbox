# Digital Image Processing — Homework 7
## Image Compression: Entropy, Lossless Coding, Binary RLE & Biorthogonal Wavelets

This directory contains the implementations, visual experiments, quantitative comparisons, and theoretical analysis for **Assignment 7** of the Digital Image Processing course, covering **first-order entropy & uniform gray-level quantization** (`RMSE`, `SNR_ms`, `PSNR`), **lossless image compression** (from-scratch Huffman coding, left-neighbor predictive coding + Huffman, and PNG), **1D binary Run-Length Encoding (RLE)** across Otsu and bit-plane decompositions, and **lossy 3-level 2D wavelet compression** using the `bior4.4` wavelet (`PyWavelets`).

All benchmark images are loaded in grayscale (`cv2.IMREAD_GRAYSCALE`) as `uint8`. Every lossless encoder/decoder is verified for bit-exact reconstruction (`np.array_equal`), and lossy reconstructions are rounded, clipped to `[0, 255]`, and cast to `uint8` for evaluation and display.

---

## Directory Structure

```text
HW-7/
├── EX07.ipynb       # Main Jupyter Notebook (implementations, plots, metrics & analysis)
├── HW7.pdf          # Assignment specification
├── Pic/             # Input images (lena_gray.bmp, cameraman.tif, barbara.bmp)
├── assets/          # Extracted figures referenced in this README
└── README.md
```

### Input Images
| Image | File | Mode | Shape | Dtype | Range `[min, max]` | Unique Levels | Mean ± Std | Raw Size ($b$) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `lena` | `Pic/lena_gray.bmp` | Grayscale | `(512, 512)` | `uint8` | `[34, 247]` | `207` | `125.16 ± 45.20` | `2,097,152` bits |
| `cameraman` | `Pic/cameraman.tif` | Grayscale | `(256, 256)` | `uint8` | `[7, 253]` | `247` | `118.72 ± 62.34` | `524,288` bits |
| `barbara` | `Pic/barbara.bmp` | Grayscale | `(512, 512)` | `uint8` | `[7, 250]` | `184` | `126.59 ± 72.06` | `2,097,152` bits |

None of the three images utilize all 256 gray levels, indicating immediate coding redundancy, while `barbara` exhibits the highest standard deviation (`72.06`) due to strong contrast and fine striped textures.

![Original Grayscale Benchmark Images](assets/01_original_benchmark_images.png)

---

## Part 1: Redundancy, Entropy & Fidelity Metrics

### 1(a). First-Order Entropy & Per-Pixel Compression Bound
Computed the first-order Shannon entropy $H$ (in bits per pixel), maximum per-pixel lossless compression ratio $C_{\max}$, and corresponding relative redundancy $R_{\max}$ for all three images:

$$H = -\sum_{k} p(r_k)\log_2 p(r_k), \qquad C_{\max} = \frac{8}{H}, \qquad R_{\max} = 1 - \frac{1}{C_{\max}} = 1 - \frac{H}{8}$$

| Image | Unique Levels | Entropy $H$ (bpp) | $C_{\max} = 8/H$ | $R_{\max}$ | Min Bits ($MN \cdot H$) | Raw Bits ($b$) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `lena_gray.bmp` | `207` | `7.3479` | `1.0887` | `8.15%` | `1,926,204` | `2,097,152` |
| `cameraman.tif` | `247` | `7.0097` | `1.1413` | `12.38%` | `459,389` | `524,288` |
| `barbara.bmp` | `184` | `7.3438` | `1.0894` | `8.20%` | `1,925,125` | `2,097,152` |

- **`cameraman`** has the most unique gray levels (`247`) yet the lowest entropy (`7.0097` bpp) and highest $C_{\max}$ (`1.1413`) because its intensity histogram is strongly concentrated in the dark coat and bright sky peaks.
- Coding pixels independently can save only **`8.15%–12.38%`**; surpassing $C_{\max}$ requires exploiting spatial correlation between neighboring pixels.

![Normalized Gray-Level Histograms and First-Order Entropy](assets/02_q1a_histograms_and_entropy.png)

---

### 1(b). Uniform Gray-Level Quantization & False Contouring (`lena_gray.bmp`)
Implemented `RMSE`, `SNR_ms`, and `PSNR`, and reduced `lena_gray.bmp` to $L \in \{64, 16, 4\}$ gray levels using a uniform mid-rise quantizer with step size $\Delta = 256 / L$ and reconstruction $\hat{f} = \lfloor f / \Delta \rfloor \Delta + \lfloor \Delta / 2 \rfloor$:

$$\text{RMSE} = \sqrt{\frac{1}{MN}\sum_{x,y}\big(\hat{f}(x,y) - f(x,y)\big)^2}, \qquad \text{SNR}_{\text{ms}} = \frac{\sum \hat{f}^2}{\sum (\hat{f} - f)^2}, \qquad \text{PSNR} = 20\log_{10}\!\left(\frac{255}{\text{RMSE}}\right)$$

| Levels ($L$) | Bits/px | Step ($\Delta$) | Active Levels | RMSE | Theory ($\Delta/\sqrt{12}$) | $\text{SNR}_{\text{ms}}$ (Linear) | $\text{SNR}_{\text{ms}}$ (dB) | PSNR (dB) |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `64` | `6` | `4` | `54` | `1.225` | `1.155` | `11,887.29` | `40.75` | `46.37` |
| `16` | `4` | `16` | `14` | `4.647` | `4.619` | `826.70` | `29.17` | `34.79` |
| `4` | `2` | `64` | `4` | `19.186` | `18.475` | `50.77` | `17.06` | `22.47` |

- **Quantitative Scaling:** Measured RMSE closely tracks the uniform quantization noise model $\Delta/\sqrt{12}$. Each $4\times$ reduction in levels (2 fewer bits/px) multiplies RMSE by $\approx 4\times$ and drops $\text{SNR}_{\text{ms}}$ and PSNR by $\approx 12\text{ dB}$ ($\approx 6.02\text{ dB/bit}$).
- **Visual Evaluation:** `L = 64` is virtually indistinguishable from the original; `L = 16` introduces visible **false contouring** across smooth gradients (cheek, shoulder, background); `L = 4` produces severe posterization and destroys fine hair and hat textures.

![](assets/03_q1b_uniform_quantization_false_contour.png)

![Quantitative Impact of Gray-Level Reduction](assets/04_q1b_quantization_rmse_snr_psnr.png)

---

## Part 2: Lossless Image Compression (Huffman, Predictive Coding & PNG)

Built a complete **Huffman encoder/decoder** from scratch (using `heapq`) and compared three lossless methods across all benchmark images—all 9 reconstructions passed exact bit-for-bit verification (`np.array_equal == True`):

1. **Direct Huffman:** Applied directly to raw pixel intensities.
2. **Predictive Coding + Huffman:** Computed left-neighbor residuals in `int16` (to avoid `uint8` overflow) and decoded exactly via row-wise cumulative summation:
   $$e(x, y) = \begin{cases} f(x, 0), & y = 0 \\ f(x, y) - f(x, y - 1), & y \ge 1 \end{cases}$$
3. **PNG (`cv2.imencode`):** Standard lossless benchmark combining spatial filtering and DEFLATE.

| Image | $H_{\text{orig}}$ (bpp) | $H_{\text{diff}}$ (bpp) | Method | Compressed Bits | Avg bpp | $C = b/b'$ | $R$ (%) |
| :--- | :---: | :---: | :--- | :---: | :---: | :---: | :---: |
| `lena_gray.bmp` | `7.3479` | `4.8912` | Direct Huffman | `1,934,420` | `7.3792` | `1.0841` | `7.76%` |
| | | | Predictive + Huffman | `1,292,354` | `4.9299` | **`1.6227`** | **`38.38%`** |
| | | | PNG | `1,294,240` | `4.9371` | `1.6204` | `38.29%` |
| `cameraman.tif` | `7.0097` | `5.0551` | Direct Huffman | `461,689` | `7.0448` | `1.1356` | `11.94%` |
| | | | Predictive + Huffman | `332,840` | `5.0787` | `1.5752` | `36.52%` |
| | | | PNG | `322,824` | `4.9259` | **`1.6241`** | **`38.43%`** |
| `barbara.bmp` | `7.3438` | `6.3183` | Direct Huffman | `1,933,797` | `7.3769` | `1.0845` | `7.79%` |
| | | | Predictive + Huffman | `1,666,522` | `6.3573` | `1.2584` | `20.53%` |
| | | | PNG | `1,641,888` | `6.2633` | **`1.2773`** | **`21.71%`** |

### Predictive Residual Concentration
| Image | Residual Std | Residual MAD | $e = 0$ | $\lvert e \rvert \le 5$ | $\lvert e \rvert \le 10$ |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `lena_gray.bmp` | `10.29` | `5.76` | `9.52%` | `70.47%` | `86.11%` |
| `cameraman.tif` | `22.77` | `9.17` | `15.48%` | `72.03%` | `81.06%` |
| `barbara.bmp` | `33.37` | `18.35` | `8.42%` | `47.36%` | `62.68%` |

- **Why Predictive Coding Wins:** Transforming pixel intensities into left-neighbor residuals collapses the broad intensity histogram into a sharply peaked Laplacian-like distribution around `0`, cutting entropy dramatically and pushing Huffman past the first-order bound to match PNG closely (reported Huffman sizes reflect the emitted bitstream; codebook header overhead is ~200–450 bytes, `< 0.2%`).
- **`barbara`** gains less (`C = 1.2584`) because its high-frequency striped fabric produces larger horizontal differences (`Std = 33.37`, only `47.36%` within `|e| <= 5`).

![Original Intensity vs. Predictive Residual Histograms](assets/05_q2_intensity_vs_residual_histograms.png)

![](assets/06_q2_lossless_compression_ratios.png)

---

## Part 3: 1D Binary Run-Length Encoding (RLE) (`cameraman.tif`)

Implemented row-wise fax-style 1D binary RLE from scratch on `cameraman.tif` (`256×256`, raw 1-bpp size $b = 65,536$ bits) across three binary planes: **Otsu thresholding** ($T = 88$), **Bit-Plane 7 (MSB)** (equivalent to $T = 128$), and **Bit-Plane 0 (LSB)**.

Each row stores 1 starting-value bit followed by $k = \lceil \log_2 W \rceil = 8$-bit integers encoding $(\text{run\_len} - 1)$:

$$b' = H \times 1 + 8 \cdot N_{\text{runs}} = 256 + 8 \cdot N_{\text{runs}}, \qquad \bar{L}_{\text{breakeven}} = \frac{8}{1 - 1/256} \approx 8.03\text{ px}$$

| Binary Plane | Exact | `1`s (%) | Total Runs ($N_{\text{runs}}$) | Avg Run (px) | Max Run (px) | RLE Bits ($b'$) | $C = b/b'$ | $R$ (%) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Otsu Binary (`T = 88`) | `True` | `73.29%` | `2,934` | `22.34` | `256` | `23,728` | **`2.7620`** | **`+63.79%`** |
| Bit-Plane 7 (MSB, `T = 128`) | `True` | `59.60%` | `6,060` | `10.81` | `256` | `48,736` | `1.3447` | `+25.63%` |
| Bit-Plane 0 (LSB) | `True` | `49.74%` | `32,279` | `2.03` | `17` | `258,488` | `0.2535` | `-294.42%` |

- **Otsu (`T = 88`):** Places the threshold cleanly in the histogram valley between the dark coat and bright background, creating long homogeneous runs (`Avg = 22.34` px) and achieving **`2.76×`** compression.
- **MSB (`T = 128`):** Cuts through mid-gray grass and ground regions, more than doubling the run count (`6,060`) and reducing compression to `1.34×`.
- **LSB (Data Expansion):** Behaves like $\text{Bernoulli}(p \approx 0.5)$ noise—measured average run length (`2.03` px) matches the theoretical expectation $\mathbb{E}[L] = 1/0.5 = 2.0$. Spending 8 bits to encode ~2-bit runs causes **`3.94×` data expansion** ($C = 0.2535$).

![](assets/07_q3_binary_planes_cameraman.png)

![1D Binary RLE Efficiency and Run-Length Distribution](assets/08_q3_rle_efficiency_and_run_distribution.png)

---

## Part 4: 3-Level Biorthogonal Wavelet Compression (`bior4.4` on `barbara.bmp`)

Applied a 3-level 2D DWT (`pywt.wavedec2(img, 'bior4.4', level=3)`) to `barbara.bmp` (`512×512`), yielding **`276,832`** total coefficients:

- **Approximation (`cA3`):** `(71, 71)` — `5,041` coefficients (`1.82%` of total), preserved untouched.
- **Detail Subbands (`271,791` total):** Level 3 `(71, 71)`, Level 2 `(134, 134)`, Level 1 `(260, 260)` across horizontal (`cH`), vertical (`cV`), and diagonal (`cD`) bands.
- **Invertibility Check (`T = 0`):** Maximum absolute reconstruction error `6.70e-10`.

Applied hard thresholding ($d_{\text{thresh}} = 0$ if $|d| < T$, else $d$) to all detail subbands for $T \in \{10, 25, 50\}$, reconstructed via `pywt.waverec2`, and benchmarked against uniform spatial quantization on the same image:

| Method | Setting | Zero All (%) | Zero Det (%) | Non-Zero Coeffs | RMSE | $\text{SNR}_{\text{ms}}$ (dB) | PSNR (dB) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Wavelet `bior4.4` | `T = 10` | `73.93%` | `75.30%` | `72,162` | `3.287` | `32.93` | `37.79` |
| Wavelet `bior4.4` | `T = 25` | `86.53%` | `88.13%` | `37,301` | `6.831` | `26.57` | `31.44` |
| Wavelet `bior4.4` | `T = 50` | `92.80%` | `94.52%` | `19,930` | `11.587` | `21.96` | `26.85` |
| Uniform Quantization | `L = 64` (6 bpp, $C = 1.33$) | — | — | — | `1.224` | `41.54` | `46.38` |
| Uniform Quantization | `L = 16` (4 bpp, $C = 2.00$) | — | — | — | `4.602` | `30.04` | `34.87` |
| Uniform Quantization | `L = 4` (2 bpp, $C = 4.00$) | — | — | — | `16.621` | `18.87` | `23.72` |

### Per-Scale Detail Sparsity (`bior4.4`)
| Threshold | Level 1 (Finest) | Level 2 (Mid) | Level 3 (Coarse) |
| :---: | :---: | :---: | :---: |
| `T = 10` | `81.31%` | `61.88%` | `42.62%` |
| `T = 25` | `91.80%` | `80.51%` | `66.06%` |
| `T = 50` | `96.60%` | `90.22%` | `81.93%` |

- **Energy Compaction & Perceptual Advantage:** Even at `T = 50`—with **`92.80%`** of all coefficients zeroed (retaining only `7.20%` / `19,930` coefficients)—wavelet compression achieves **`26.85 dB` PSNR**, outperforming `L = 4` uniform quantization (`23.72 dB`) with **zero false contouring**.
- **Spatial vs. Frequency Trade-Off:** Wavelet thresholding concentrates error in fine high-frequency textures (e.g., the striped scarf) while preserving smooth skin gradients and major edges; uniform spatial quantization allocates bits equally across every pixel, causing harsh banding on smooth regions.

![](assets/09_q4_wavelet_bior44_reconstructions.png)

![Wavelet (bior4.4) vs. Uniform Spatial Quantization](assets/10_q4_wavelet_vs_uniform_quantization.png)

![Wavelet Reconstruction Error Maps](assets/11_q4_wavelet_reconstruction_error_maps.png)

![Wavelet PSNR and Per-Scale Sparsity](assets/12_q4_wavelet_psnr_and_scale_sparsity.png)

---

## Key Theoretical Takeaways

1. **Matching the Algorithm to the Redundancy Type:**
   - **Coding Redundancy Only (Direct Huffman):** Strictly bounded by first-order entropy ($C_{\max} \approx 1.09\text{–}1.14$), leaving spatial correlation untouched.
   - **Spatial Redundancy (Predictive Coding + Huffman):** Decorrelating adjacent pixels before entropy coding slashes residual entropy and brings a simple custom pipeline within ~1–3% of PNG.
2. **When Run-Length Encoding Succeeds vs. Backfires:**
   - RLE excels on binary images with long contiguous runs (scanned text/fax, clean logos, segmentation masks, Otsu/MSB planes), but fails catastrophically on high-entropy or pseudo-random bitstreams (dithered images, checkerboard textures, LSB planes), where fixed-width run counters inflate size by nearly $4\times$.
3. **Why Transform Coding Outperforms Spatial Quantization:**
   - The `bior4.4` DWT compacts image energy into a tiny coarse approximation subband (`cA3`, `1.82%` of coefficients) and sparse edge-localized details. Hard thresholding selectively discards visually less sensitive high-frequency detail without introducing the false contouring inherent to uniform spatial quantization.

---

## Requirements & Usage

Install dependencies:

```bash
pip install opencv-python numpy matplotlib PyWavelets jupyter
```

Run the notebook from inside the `HW-7/` directory:

```bash
jupyter notebook EX07.ipynb
```