import requests
from typing import Optional
from pyzbar.pyzbar import decode
from PIL import Image
import io

OPENFOODFACTS_URL = "https://world.openfoodfacts.org/api/v0/product"

def fetch_openfoodfacts(barcode: str) -> Optional[dict]:
    """
    Fetch product details from OpenFoodFacts API using a barcode string.
    """
    try:
        resp = requests.get(f"{OPENFOODFACTS_URL}/{barcode}.json", timeout=10)
        if resp.status_code == 200:
            data = resp.json()
            if data.get("status") == 1:
                return data.get("product", {})
    except Exception:
        return None
    return None

def decode_barcode(image_bytes: bytes) -> Optional[str]:
    """
    Decode barcode from raw image bytes using pyzbar.
    Returns the first detected barcode string, or None if not found.
    """
    try:
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        decoded = decode(img)
        if not decoded:
            return None
        # Take the first barcode found
        return decoded[0].data.decode("utf-8")
    except Exception:
        return None
