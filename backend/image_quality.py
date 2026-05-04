import cv2
import numpy as np

def validate_label(image_bytes):
    img = cv2.imdecode(
        np.frombuffer(image_bytes, np.uint8),
        cv2.IMREAD_COLOR
    )

    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)

    # Blur check
    blur = cv2.Laplacian(gray, cv2.CV_64F).var()
    if blur < 100:
        return False, "Image is blurry. Hold camera steady."

    # Size check
    h, w = gray.shape
    if h < 600 or w < 400:
        return False, "Bring the label closer."

    # Contrast check
    contrast = gray.std()
    if contrast < 40:
        return False, "Lighting too low."

    return True, "Perfect. Ready for analysis."
