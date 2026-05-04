import 'package:flutter/material.dart';

/// Gender options for user profile
enum Gender { male, female, other }

/// Dietary goals for personalization
enum DietaryGoal { weight_loss, muscle_gain, heart_health, blood_sugar_control }

/// Risk levels for product assessment
enum RiskLevel { low, medium, high }

/// User health profile for personalization
class HealthProfile {
  final String id;
  final String username;
  final String email;
  bool hasDiabetes;
  bool hasHypertension;
  bool hasHeartDisease;
  String goal;
  List<String> allergies;
  int age;
  Gender gender;
  List<DietaryGoal> dietaryGoals;

  HealthProfile({
    required this.id,
    this.username = "Guest",
    this.email = "",
    this.hasDiabetes = false,
    this.goal = "General health",
    this.hasHypertension = false,
    this.hasHeartDisease = false,
    List<String>? allergies,
    this.age = 25,
    this.gender = Gender.female,
    List<DietaryGoal>? dietaryGoals,
  })  : allergies = allergies ?? [],
        dietaryGoals = dietaryGoals ?? [];

  Map<String, dynamic> toJson() => {
        "id": id,
        "hasDiabetes": hasDiabetes,
        "hasHypertension": hasHypertension,
        "hasHeartDisease": hasHeartDisease,
        "allergies": allergies,
        "age": age,
        "gender": gender.name,
        "dietaryGoals": dietaryGoals.map((e) => e.name).toList(),
      };

  static HealthProfile fromJson(Map<String, dynamic>? j) => HealthProfile(
        id: j?["id"] ?? "default",
        hasDiabetes: j?["hasDiabetes"] ?? false,
        hasHypertension: j?["hasHypertension"] ?? false,
        hasHeartDisease: j?["hasHeartDisease"] ?? false,
        allergies: List<String>.from(j?["allergies"] ?? []),
        age: (j?["age"] ?? 25) as int,
        gender: Gender.values.firstWhere(
          (g) => g.name == (j?["gender"] ?? "female"),
          orElse: () => Gender.female,
        ),
        dietaryGoals: ((j?["dietaryGoals"] ?? []) as List)
            .map((s) => DietaryGoal.values.firstWhere(
                  (d) => d.name == s,
                  orElse: () => DietaryGoal.blood_sugar_control,
                ))
            .toList(),
      );
}

/// Nutrient information for a product
class NutrientInfo {
  final String name;
  final double value;
  final String unit;
  final double? dailyPercentage;

  NutrientInfo({
    required this.name,
    required this.value,
    required this.unit,
    this.dailyPercentage,
  });

  factory NutrientInfo.fromJson(Map<String, dynamic> json) {
    return NutrientInfo(
      name: json['name'] ?? '',
      value: (json['value'] ?? 0).toDouble(),
      unit: json['unit'] ?? '',
      dailyPercentage: (json['dailyPercentage'] is num)
          ? (json['dailyPercentage'] as num).toDouble()
          : null,
    );
  }
}

/// Product details
class Product {
  final String id;
  final String barcode;
  final String name;
  final String brand;
  final String? imageUrl;
  final List<String> ingredients;
  final List<NutrientInfo> nutrients;
  final String servingSize;
  final List<String> allergens;
  final String? category;

  Product({
    required this.id,
    required this.barcode,
    required this.name,
    required this.brand,
    this.imageUrl,
    required this.ingredients,
    required this.nutrients,
    required this.servingSize,
    required this.allergens,
    this.category,
  });

  factory Product.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return Product(
        id: "", barcode: "", name: "Unknown", brand: "Unknown",
        ingredients: [], nutrients: [], servingSize: "", allergens: [],
      );
    }
    return Product(
      id: (json['id'] ?? json['code'] ?? '').toString(),
      barcode: (json['barcode'] ?? json['code'] ?? '').toString(),
      name: (json['name'] ?? json['product_name'] ?? 'Unknown').toString(),
      brand: (json['brand'] ?? json['brands'] ?? 'Unknown').toString().split(',').first,
      imageUrl: json['imageUrl'] ?? json['image_front_url'] ?? json['image_url'],
      ingredients: List<String>.from(json['ingredients'] ?? []),
      nutrients: (json['nutrients'] as List? ?? []).map((n) => NutrientInfo.fromJson(n)).toList(),
      servingSize: (json['servingSize'] ?? json['serving_size'] ?? '').toString(),
      allergens: List<String>.from(json['allergens'] ?? json['allergens_tags'] ?? []),
      category: (json['category'] ?? json['categories'] ?? '').toString().split(',').first,
    );
  }
}

class ShapContribution {
  final String ingredient;
  final double contribution;
  final String explanation;
  ShapContribution({required this.ingredient, required this.contribution, required this.explanation});
}

/// Risk assessment result
class RiskAssessment {
  final RiskLevel level;
  final double score;
  final List<ShapContribution> shapContributions;
  final String summary;
  final List<String> warnings;
  final List<String> recommendations;

  RiskAssessment({
    required this.level,
    required this.score,
    required this.shapContributions,
    required this.summary,
    required this.warnings,
    required this.recommendations,
  });

  factory RiskAssessment.fromJson(Map<String, dynamic>? j) {
    if (j == null) return RiskAssessment(level: RiskLevel.low, score: 0, shapContributions: [], summary: "", warnings: [], recommendations: []);
    
    double score = (j['risk_score'] ?? j['score'] ?? 0).toDouble();
    String levelStr = j['risk_level'] ?? j['level'] ?? 'low';
    RiskLevel level = levelStr == 'high' ? RiskLevel.high : (levelStr == 'medium' ? RiskLevel.medium : RiskLevel.low);

    return RiskAssessment(
      level: level,
      score: score,
      shapContributions: [], 
      summary: "Risk Score: $score",
      warnings: List<String>.from(j['warnings'] ?? []),
      recommendations: List<String>.from(j['recommendations'] ?? []),
    );
  }
}

/// Scan result - FIXED NAMES TO MATCH YOUR HISTORY AND HOME SCREENS
class ScanResult {
  final String id;
  final Product product;
  final RiskAssessment riskAssessment; // MATCHES UI: s.riskAssessment
  final DateTime scannedAt;            // MATCHES UI: s.scannedAt
  final String healthProfileId;

  ScanResult({
    required this.id,
    required this.product,
    required this.riskAssessment,
    required this.scannedAt,
    required this.healthProfileId,
  });

  factory ScanResult.fromJson(Map<String, dynamic>? j) {
    if (j == null) return ScanResult(id: "", product: Product.fromJson({}), riskAssessment: RiskAssessment.fromJson({}), scannedAt: DateTime.now(), healthProfileId: "");
    
    return ScanResult(
      id: j['id'] ?? "",
      product: Product.fromJson(j['product'] ?? {}),
      riskAssessment: RiskAssessment.fromJson(j['risk'] ?? j['riskAssessment'] ?? {}),
      scannedAt: DateTime.tryParse(j['scannedAt'] ?? "") ?? DateTime.now(),
      healthProfileId: j['healthProfileId'] ?? "",
    );
  }
}