import base64
import json
import os

os.makedirs("assets", exist_ok=True)

# Format: (cell_idx, png_order_in_cell): output_filename
targets = {
    "EX04.ipynb": {
        (3, 0):  "q1_dft_spectra.png",             # In[30] - Original images, Magnitude & Phase spectra
        (4, 0):  "q1_phase_swap.png",              # In[31] - Magnitude/Phase swap reconstructions
        (7, 0):  "q2_ilpf_lena.png",               # In[33] - Ideal LPF (ringing effect)
        (7, 1):  "q2_glpf_lena.png",               # In[33] - Gaussian LPF (smooth blur)
        (8, 0):  "q2_glpf_vs_spatial.png",         # In[34] - Frequency GLPF vs Spatial Kernels
        (10, 1): "q3_ghpf_cameraman.png",          # In[35] - Gaussian HPF across D0
        (11, 0): "q3_ghpf_vs_laplacian_sobel.png", # In[36] - Frequency GHPF vs Laplacian & Sobel
        (13, 0): "q4_unsharp_highboost.png",       # In[37] - Unsharp Masking & High-Boost (F-16)
        (16, 0): "q5_hfe_histeq.png",              # In[39] - HFE + Histogram Equalization
        (17, 0): "q5_hfe_ab_grid.png",             # In[40] - HFE (a, b) parameter grid
        (19, 0): "q6_homomorphic_cameraman.png",   # In[41] - Homomorphic Filtering on Cameraman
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
