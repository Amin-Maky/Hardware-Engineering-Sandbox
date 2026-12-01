import base64
import json
import os

os.makedirs("assets", exist_ok=True)

# Format: (cell_idx, png_order_in_cell): output_filename
targets = {
    "EX05.ipynb": {
        (2, 0):  "01_original_images.png",           # In[2]  - Original boat.png & lena.jpg
        (5, 0):  "02_q1_gaussian_averaging.png",     # In[4]  - Q1: Gaussian noise & 3x3 / 5x5 Averaging
        (9, 0):  "03_q2_salt_pepper_median.png",     # In[6]  - Q2: Salt & Pepper, Iterative Median & PSNR curve
        (13, 0): "04_q3_sinusoidal_notch_reject.png", # In[8]  - Q3: Sinusoidal noise, Spectrum & Butterworth Notch Reject
        (17, 0): "05_q4_turbulence_restoration.png",  # In[10] - Q4: Turbulence, Direct/Limited Inverse & Wiener
        (17, 1): "06_q4_parameter_sensitivity.png",   # In[10] - Q4: D0 & K parameter sensitivity curves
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
