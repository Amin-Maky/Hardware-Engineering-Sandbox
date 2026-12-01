import base64
import json
import os

os.makedirs("assets", exist_ok=True)

# Format: (cell_idx, png_order_in_cell): output_filename
targets = {
    "EX03.ipynb": {
        (3, 0):  "q0_input_images.png",             # In[3]  - All 7 input images
        (6, 4):  "q1_root_n4_img3.png",             # In[6]  - Root (n=4) on img3
        (6, 9):  "q1_power_n4_img4.png",            # In[6]  - Power (n=4) on img4
        (9, 1):  "q2_contrast_stretching_img6.png", # In[8]  - Custom Contrast Stretching on img6
        (10, 0): "q2_gray_level_slicing_img1.png",  # In[9]  - Gray-Level Slicing on img1
        (13, 0): "q3_normalized_histograms.png",    # In[11] - Normalized Histograms & Classes
        (14, 3): "q4_hist_eq_img6.png",             # In[12] - Global Histogram Equalization (img6)
        (16, 1): "q5_local_eq_vs_clahe_img6.png",   # In[13] - Local EQ (5x5) vs CLAHE (img6)
        (19, 0): "bonus_histogram_matching.png",    # In[15] - Histogram Matching (img3 -> img7)
        (19, 1): "bonus_bit_plane_slicing.png",     # In[15] - Bit-Plane Slicing (img7)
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
