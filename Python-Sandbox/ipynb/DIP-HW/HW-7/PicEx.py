import base64
import json
import os

os.makedirs("assets", exist_ok=True)

# Format: (cell_idx, png_order_in_cell): output_filename
targets = {
    "EX07.ipynb": {
        (3, 0):  "01_original_benchmark_images.png",              # In[2]  - Original Grayscale Benchmark Images (lena, cameraman, barbara)
        (6, 0):  "02_q1a_histograms_and_entropy.png",             # In[3]  - Q1(a): Normalized Gray-Level Histograms & First-Order Entropy
        (8, 0):  "03_q1b_uniform_quantization_false_contour.png", # In[4]  - Q1(b): Uniform Gray-Level Quantization of lena & False Contouring
        (8, 1):  "04_q1b_quantization_rmse_snr_psnr.png",         # In[4]  - Q1(b): Quantitative Impact (RMSE, SNR_ms & PSNR vs. Gray Levels)
        (12, 0): "05_q2_intensity_vs_residual_histograms.png",    # In[6]  - Q2: Original Intensity vs. Predictive Residual Histograms
        (12, 1): "06_q2_lossless_compression_ratios.png",         # In[6]  - Q2: Lossless Compression Ratio Comparison Across Methods & Images
        (16, 0): "07_q3_binary_planes_cameraman.png",             # In[8]  - Q3: Binary Representations of cameraman.tif for 1D RLE
        (16, 1): "08_q3_rle_efficiency_and_run_distribution.png", # In[8]  - Q3: 1D Binary RLE Compression Ratio & Run-Length Distribution
        (20, 0): "09_q4_wavelet_bior44_reconstructions.png",      # In[10] - Q4: 3-Level Wavelet Compression (bior4.4) on barbara.bmp + Zoom
        (20, 1): "10_q4_wavelet_vs_uniform_quantization.png",     # In[10] - Q4: Edge & Texture Zoom: Wavelet (bior4.4) vs. Uniform Quantization
        (20, 2): "11_q4_wavelet_reconstruction_error_maps.png",   # In[10] - Q4: Spatial Distribution of Wavelet Reconstruction Error
        (20, 3): "12_q4_wavelet_psnr_and_scale_sparsity.png",     # In[10] - Q4: PSNR vs. Zeroed Coeffs (%) & Zeroed Detail Coeffs by Scale
    }
}

for nb_path, cell_map in targets.items():
    with open(nb_path, "r", encoding="utf-8") as f:
        nb = json.load(f)
    for (cell_idx, png_idx), out_name in cell_map.items():
        pngs = [
            out.get("data", {}).get("image/png")
            for out in nb["cells"][cell_idx].get("outputs", [])
            if out.get("data", {}).get("image/png")
        ]
        img_b64 = pngs[png_idx]
        if isinstance(img_b64, list):
            img_b64 = "".join(img_b64)
        with open(os.path.join("assets", out_name), "wb") as img_f:
            img_f.write(base64.b64decode(img_b64))
        print(f"Saved assets/{out_name}")
