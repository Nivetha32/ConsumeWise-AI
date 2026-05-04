from typing import Dict
from .schemas import RiskRequest, RiskResponse

def normalize(v: float, max_v: float) -> float:
    if max_v <= 0: return 0.0
    n = max(0.0, min(v / max_v, 1.0))
    return round(n, 4)

def weights_for_profile(conditions):
    wsugar = 0.9 if "diabetes" in conditions else 0.5
    wsodium = 0.8 if "hypertension" in conditions else 0.4
    wfat = 0.6 if "hyperlipidemia" in conditions else 0.4
    return wsugar, wsodium, wfat

def compute_risk_score(req: RiskRequest) -> RiskResponse:
    sugar_n = normalize(req.nutrition.sugar_g, 30)
    sodium_n = normalize(req.nutrition.sodium_mg, 2300)
    fat_n = normalize(req.nutrition.fat_g, 22)

    wsugar, wsodium, wfat = weights_for_profile(req.profile.conditions)
    R = wsugar * sugar_n + wsodium * sodium_n + wfat * fat_n

    if R <= 0.4: level = "Low"
    elif R <= 0.8: level = "Medium"
    else: level = "High"

    return RiskResponse(
        risk_score=round(R, 4),
        risk_level=level,
        contrib={
            "sugar": round(wsugar * sugar_n, 4),
            "sodium": round(wsodium * sodium_n, 4),
            "fat": round(wfat * fat_n, 4),
        },
        recommendations=[
            "Choose whole‑grain options",
            "Reduce added sugar intake",
            "Limit salty snacks"
        ]
    )

def calculate_risk(req: RiskRequest) -> RiskResponse:
    return compute_risk_score(req)
