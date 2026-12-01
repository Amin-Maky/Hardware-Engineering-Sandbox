import base64
import json
import os

os.makedirs("assets", exist_ok=True)

targets = {
    "EX02.ipynb": {
        2: "q1_grayscale_images.png",      # In[2] - 4 Grayscale Images
        6: "q2_brightness_contrast.png",   # In[5] - Brightness & Contrast
        8: "q3_spatial_resolution.png",    # In[6] - Spatial Downsampling
        10: "q4_intensity_quantization.png",  # In[7] - Uniform Quantization
        12: "q5_arithmetic_operations.png",   # In[8] - Image Arithmetic
    }
}

for nb_path, cell_map in targets.items():
    with open(nb_path, "r", encoding="utf-8") as f:
        nb = json.load(f)
    for cell_idx, out_name in cell_map.items():
        for out in nb["cells"][cell_idx].get("outputs", []):
            img_b64 = out.get("data", {}).get("image/png")
            if img_b64:
                if isinstance(img_b64, list):
                    img_b64 = "".join(img_b64)
                with open(os.path.join("assets", out_name), "wb") as img_f:
                    img_f.write(base64.b64decode(img_b64))
                print(f"Saved assets/{out_name}")
                break
