import base64
import json
import os

os.makedirs("assets", exist_ok=True)

targets = {
    "01_Read_Write_Display_OpenCV.ipynb": {
        12: "nb1_bgr_display.png",
        68: "nb1_original_crop_modified.png",
    },
    "02_Basic_Image_Operations_in_OpenCV.ipynb": {
        14: "nb2_rotation_90cw.png",
        22: "nb2_flip_horizontal.png",
        39: "nb2_brightness_contrast.png",
        47: "nb2_thresholding.png",
        53: "nb2_gaussian_blur.png",
        58: "nb2_canny_edges.png",
    },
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

