# Digital Image Processing — Homework 1 (OpenCV Fundamentals)

This repository contains the first homework assignment for the **Digital Image Processing (DIP)** course. The goal of this assignment is to get familiar with the Jupyter Notebook / OpenCV workflow, execute core image I/O and processing routines, and document both the code behavior and visual outputs.

> **Language Note:** The Jupyter notebooks contain detailed cell-by-cell explanations in **Persian (Farsi)**. This `README.md` serves as the complete **English documentation** and visual summary for both notebooks.

---

## Repository Structure

```text
HW-1/
├── 01_Read_Write_Display_OpenCV.ipynb          # Image I/O, color spaces, NumPy representation & pixel access
├── 02_Basic_Image_Operations_in _OpenCV.ipynb  # Geometric transforms, intensity adjustments, filtering & edges
├── Me.jpg                                      # Input sample image (736×736 RGB)
├── SaveMe.jpg                                  # Output image saved via cv2.imwrite()
├── assets/                                     # Exported visual outputs referenced in this README
└── README.md
```

---

## Prerequisites & Setup

Tested with **Python 3.14** (Anaconda) and the following libraries:

```bash
pip install opencv-python numpy matplotlib jupyter
```

To run the notebooks locally:

```bash
jupyter notebook
```

> **Note:** Update `image_path` / `output_path` in the notebooks to relative paths (`"Me.jpg"` and `"SaveMe.jpg"`) if you are running them on a different machine.

---

## Notebook 1: Read, Write & Display Images in OpenCV

**Notebook:** [`01_Read_Write_Display_OpenCV.ipynb`](01_Read_Write_Display_OpenCV.ipynb)

This notebook introduces how OpenCV loads, displays, stores, and represents digital images as NumPy arrays.

### Topics Covered
1. **Environment Check & Imports:** Verifying the Python version (`sys.version`) and importing `cv2`, `matplotlib.pyplot`, and `os`.
2. **Reading & Displaying Images:**
   - Loading images with `cv2.imread()` (returns a NumPy `ndarray` in **BGR** channel order).
   - Displaying via OpenCV windows (`cv2.imshow()`, `cv2.destroyAllWindows()`) vs. inline rendering with Matplotlib (`plt.imshow()`).
   - Fixing the **BGR → RGB** color mismatch using `cv2.cvtColor(image, cv2.COLOR_BGR2RGB)`, hiding axes (`plt.axis("off")`), adding titles, and controlling figure size (`figsize=(10, 10)`).
3. **Saving & Batch Directory Processing:**
   - Saving an image back to disk with `cv2.imwrite()` (returns `True` on success).
   - Listing directory contents (`os.listdir()`), validating readable images (`image is not None`), and filtering files strictly by image extension (`.jpg`, `.jpeg`, `.png`, `.bmp`).
4. **Images as NumPy Arrays:**
   - Inspecting array type (`numpy.ndarray`), dimensions (`736 × 736 × 3`), and data type (`uint8`, range `0–255`).
   - Accessing individual pixel values (`image[100, 200]` → `[126, 87, 79]` in BGR order).
   - Splitting BGR channels with `cv2.split()` and visualizing Red, Green, and Blue channels individually in grayscale.
   - Loading directly in grayscale using `cv2.IMREAD_GRAYSCALE` (shape `(736, 736)`).
5. **Cropping & Direct Pixel/Region Manipulation:**
   - Cropping via NumPy slicing (`image[100:500, 200:700]`).
   - Modifying a single pixel (`image[100, 200] = [0, 0, 255]`) and a `200×200` rectangular region (`image[100:300, 200:400] = [0, 0, 255]`) to pure red in BGR format.

### Key Visual Outputs

**BGR vs. Matplotlib RGB Interpretation (`plt.imshow(image)` without conversion):**

![BGR Channel Mismatch in Matplotlib](assets/nb1_bgr_display.png)

**Original Image vs. Cropped Region vs. Red-Modified Region (`200×200`):**

![Original, Crop, and Modified Region Comparison](assets/nb1_original_crop_modified.png)

---

## Notebook 2: Basic Image Operations in OpenCV

**Notebook:** [`02_Basic_Image_Operations_in _OpenCV.ipynb`](02_Basic_Image_Operations_in%20_OpenCV.ipynb)

This notebook explores fundamental spatial, intensity, filtering, and edge-detection operations using OpenCV, comparing each transformed result side-by-side with the original image.

### Summary of Operations

| Category | Operation | OpenCV Function & Parameters | Description |
| :--- | :--- | :--- | :--- |
| **Geometric** | Resizing | `cv2.resize(image, (500, 500))` | Downscales the `736×736` image to `500×500`. |
| **Geometric** | Cropping | `image[100:500, 200:700]` | Extracts a `400×500` ROI via array slicing. |
| **Geometric** | Rotation | `cv2.rotate(image, flag)` | Rotates by `90° CW`, `90° CCW`, and `180°`. |
| **Geometric** | Flipping | `cv2.flip(image, flipCode)` | Mirrors horizontally (`1`), vertically (`0`), and along both axes (`-1`). |
| **Intensity** | Brightness | `cv2.add(image, 50)` / `cv2.subtract(image, 50)` | Shifts intensity with safe `uint8` saturation/clipping (`[0, 255]`). |
| **Intensity** | Contrast & Linear Transform | `cv2.convertScaleAbs(image, alpha=1.5, beta=0/30)` | Applies $\text{New} = \alpha \cdot \text{Old} + \beta$ with clipping. |
| **Color & Binary** | Grayscale | `cv2.IMREAD_GRAYSCALE` & `cv2.cvtColor(..., COLOR_BGR2GRAY)` | Converts 3-channel BGR to single-channel grayscale. |
| **Color & Binary** | Thresholding | `cv2.threshold(gray, 127, 255, cv2.THRESH_BINARY)` | Segments image into pure black (`0`) and white (`255`). |
| **Filtering** | Box & Gaussian Blur | `cv2.blur(image, (5, 5))` / `cv2.GaussianBlur(image, (5, 5), 0)` | Smooths noise using uniform vs. Gaussian-weighted `5×5` kernels. |
| **Features** | Edge Detection | `cv2.Canny(gray, 100, 200)` | Extracts crisp object boundaries via Canny hysteresis thresholding. |

### Key Visual Outputs

**Rotation (`90° Clockwise`) & Horizontal Flip (`flipCode = 1`):**

![Rotation 90 Clockwise](assets/nb2_rotation_90cw.png)
![Horizontal Flip](assets/nb2_flip_horizontal.png)

**Combined Brightness & Contrast Adjustment (`alpha = 1.5, beta = 30`):**

![Brightness and Contrast Adjustment](assets/nb2_brightness_contrast.png)

**Binary Thresholding (`threshold = 127`) & Gaussian Blurring (`5×5` Kernel):**

![Binary Thresholding](assets/nb2_thresholding.png)
![Gaussian Blurring](assets/nb2_gaussian_blur.png)

**Canny Edge Detection (`threshold1 = 100, threshold2 = 200`):**

![Canny Edge Detection](assets/nb2_canny_edges.png)

---

## Key Takeaways

- **BGR vs. RGB:** OpenCV reads and writes images in **BGR** order, whereas Matplotlib expects **RGB**. Always convert before plotting with Matplotlib, and keep BGR when saving with `cv2.imwrite()`.
- **Saturated Arithmetic:** Using `cv2.add()` / `cv2.subtract()` clips pixel intensities cleanly to `[0, 255]`, avoiding the modulo wrap-around artifacts of raw `uint8` NumPy addition/subtraction.
- **Gaussian vs. Box Blur:** Gaussian blurring preserves edge structure more naturally than simple box averaging because center pixels receive higher weights.
- **Canny Hysteresis:** Using two thresholds (`100` and `200`) suppresses weak noise edges while preserving continuous contours connected to strong edges.
