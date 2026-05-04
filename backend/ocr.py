import pytesseract
from PIL import Image
import io
import re
import cv2
import numpy as np

def smart_ocr(image_bytes: bytes) -> str:
    """Enhanced OCR that tries 8 orientations (rotations + mirrors) to fix 'inverted' web images."""
    try:
        nparr = np.frombuffer(image_bytes, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        if img is None:
            return ""

        # Orientations to try: 
        # 1. Original
        # 2. 90 CW
        # 3. 180
        # 4. 90 CCW
        # 5. Horizontal Flip (Mirror)
        # 6. Mirror + 90 CW
        # 7. Mirror + 180
        # 8. Mirror + 90 CCW
        
        orientations = [
            img,
            cv2.rotate(img, cv2.ROTATE_90_CLOCKWISE),
            cv2.rotate(img, cv2.ROTATE_180),
            cv2.rotate(img, cv2.ROTATE_90_COUNTERCLOCKWISE),
            cv2.flip(img, 1),
            cv2.rotate(cv2.flip(img, 1), cv2.ROTATE_90_CLOCKWISE),
            cv2.rotate(cv2.flip(img, 1), cv2.ROTATE_180),
            cv2.rotate(cv2.flip(img, 1), cv2.ROTATE_90_COUNTERCLOCKWISE),
        ]
        
        best_text = ""
        best_score = 0
        
        # Keywords to identify a "good" nutrional label read
        keywords = ["energy", "sugar", "protein", "fat", "sodium", "carbohydrate", "fiber", "salt", "calories", "kcal", "nutritional", "nutrition"]
        
        for trial in orientations:
            gray = cv2.cvtColor(trial, cv2.COLOR_BGR2GRAY)
            # Enhance contrast
            processed = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY | cv2.THRESH_OTSU)[1]
            
            text = pytesseract.image_to_string(processed, config='--psm 6').lower()
            
            # Count how many nutrition keywords we found in this orientation
            score = sum(1 for kw in keywords if kw in text)
            
            if score > best_score:
                best_score = score
                best_text = text
                
        return best_text
    except Exception as e:
        print(f"OCR Error: {e}")
        return ""


def extract_nutrients_from_text(text: str) -> list:
    """Parse nutrition values from OCR text with robust regex for different formats."""
    nutrients = []
    
    def find_value(patterns, text):
        for pattern in patterns:
            match = re.search(pattern, text, re.IGNORECASE)
            if match:
                try:
                    return float(match.group(1))
                except (ValueError, IndexError):
                    continue
        return None
    
    # Energy / Calories (Handles: Energy 200kcal, Calories: 150, etc.)
    val = find_value([
        r'energy.*?(\d+\.?\d*)\s*(?:kcal|cal)',
        r'calories?\s*.*?(\d+\.?\d*)',
        r'kj.*?(\d+\.?\d*)' # can convert kj later if needed
    ], text)
    if val:
        nutrients.append({"name": "Calories", "value": val, "unit": "kcal"})
    
    # Protein
    val = find_value([r'protein\s*.*?(\d+\.?\d*)\s*g'], text)
    if val:
        nutrients.append({"name": "Protein", "value": val, "unit": "g"})
    
    # Sugar
    val = find_value([r'(?:total\s+)?sugars?\s*.*?(\d+\.?\d*)\s*g', r'sugar\s*.*?(\d+\.?\d*)\s*g'], text)
    if val:
        nutrients.append({"name": "Sugar", "value": val, "unit": "g"})

    # Total Fat
    val = find_value([r'(?:total\s+)?fat\s*.*?(\d+\.?\d*)\s*g', r'fat\s*.*?(\d+\.?\d*)\s*g'], text)
    if val:
        nutrients.append({"name": "Fat", "value": val, "unit": "g"})
    
    # Saturated Fat
    val = find_value([r'saturated\s+(?:fat|fatty acids)\s*.*?(\d+\.?\d*)\s*g'], text)
    if val:
        nutrients.append({"name": "Saturated Fat", "value": val, "unit": "g"})
    
    # Sodium / Salt (Model interprets 'salt_100g' in grams)
    val = find_value([r'sodium\s*.*?(\d+\.?\d*)\s*(?:mg|g)'], text)
    if val:
        # Convert mg of sodium to grams of salt: (mg / 1000) * 2.5
        nutrients.append({"name": "Salt", "value": round((val / 1000) * 2.5, 2), "unit": "g"})
    else:
        # Fallback to salt in grams directly
        salt = find_value([r'salt\s*.*?(\d+\.?\d*)\s*g'], text)
        if salt:
            nutrients.append({"name": "Salt", "value": salt, "unit": "g"})
    
    # Carbohydrates
    val = find_value([r'carbohydrate\s*.*?(\d+\.?\d*)\s*g', r'carbs\s*.*?(\d+\.?\d*)\s*g'], text)
    if val:
        nutrients.append({"name": "Carbohydrate", "value": val, "unit": "g"})

    return nutrients
