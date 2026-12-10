import base64
import json
import os

os.makedirs("assets", exist_ok=True)

# Format: (cell_idx, png_order_in_cell): output_filename
targets = {
    "EX06.ipynb": {
        (2, 0):  "01_original_images.png",           # In[2] - Original lena.jpg (RGB) & boat.png (Grayscale)
        (4, 0):  "02_q1_color_spaces_rgb_hsv_yuv.png", # In[3] - Part 1 Q1: RGB, HSV & YUV channel decomposition
        (7, 0):  "03_q2_color_edge_vector_vs_scalar.png", # In[4] - Part 1 Q2: Di Zenzo vector vs. scalar Sobel
        (10, 0): "04_p2_haar_wavelet_subbands.png",  # In[5] - Part 2 (a): 1-Level 2D Haar DWT (cA, |cH|, |cV|, |cD|)
        (11, 0): "05_p2_wavelet_edge_reconstruction.png", # In[6] - Part 2 (b): IDWT edge reconstruction (cA = 0)
        (12, 0): "06_p2_wavelet_vs_sobel.png",       # In[7] - Part 2 (c): Haar Wavelet (cA = 0) vs. Sobel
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
