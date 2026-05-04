from pydantic import BaseModel
from typing import List, Optional, Dict

class HealthProfile(BaseModel):
    age: int
    gender: str
    conditions: List[str] = []

class NutrientInfo(BaseModel):
    name: str
    value: float
    unit: str
    dailyPercentage: Optional[float] = None

class Product(BaseModel):
    id: str
    barcode: Optional[str] = None
    name: str
    brand: str
    imageUrl: Optional[str] = None
    ingredients: List[str]
    nutrients: List[NutrientInfo]
    servingSize: Optional[str] = None
    allergens: List[str] = []
    category: Optional[str] = None

class Nutrition(BaseModel):
    product_name: Optional[str] = None
    sugar_g: float = 0.0
    sodium_mg: float = 0.0
    fat_g: float = 0.0
    calories_kcal: float = 0.0
    ingredients: List[str] = []

class RiskRequest(BaseModel):
    profile: HealthProfile
    nutrition: Nutrition
    product: Optional[Product] = None

class RiskResponse(BaseModel):
    risk_score: float
    risk_level: str
    contrib: Optional[Dict[str, float]] = None
    recommendations: Optional[List[str]] = None
