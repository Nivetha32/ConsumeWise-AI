import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models.dart';

class OpenFoodFactsService {
  static const _baseHost = 'world.openfoodfacts.org';
  static String get _backend => kIsWeb ? 'http://127.0.0.1:8000' : 'http://10.0.2.2:8000';

  /// Search products by name/keyword via backend proxy (to avoid CORS)
  static Future<List<Product>> searchProducts(String query, {int pageSize = 15}) async {
    try {
      // Correctly handle the base URL whether it's 127.0.0.1 or 10.0.2.2
      final authority = kIsWeb ? '127.0.0.1:8000' : '10.0.2.2:8000';
      final url = Uri.http(authority, '/search', {'q': query});
      
      final res = await http.get(url, headers: {
        'Accept': 'application/json',
      });
      if (res.statusCode != 200) {
        debugPrint("Proxy Search Error: ${res.statusCode}");
        return [];
      }
      
      final data = jsonDecode(res.body);
      final products = (data["products"] as List? ?? []);
      
      return products
          .map<Product>((p) => _mapProduct(p))
          .toList();
    } catch (e) {
      debugPrint("Proxy Search Exception: $e");
      return [];
    }
  }

  /// Fetch product by barcode via backend proxy (to avoid CORS)
  static Future<Product?> fetchByBarcode(String barcode) async {
    try {
      final authority = kIsWeb ? '127.0.0.1:8000' : '10.0.2.2:8000';
      final url = Uri.http(authority, '/scan-proxy/$barcode');
      
      final res = await http.get(url, headers: {
        'Accept': 'application/json',
      });
      if (res.statusCode != 200) {
        debugPrint("Proxy Barcode Error: ${res.statusCode}");
        return null;
      }
      
      final body = jsonDecode(res.body);
      final p = body["product"];
      if (p == null) {
        debugPrint("Proxy Barcode: Product not found");
        return null;
      }
      return _mapProduct(p);
    } catch (e) {
      debugPrint("Proxy Barcode Exception: $e");
      return null;
    }
  }

  /// Map raw JSON to Product model
  static Product _mapProduct(dynamic p) {
    final nutrients = <NutrientInfo>[];

    void addN(String name, dynamic val, String unit) {
      if (val != null) {
        final parsed = double.tryParse(val.toString());
        if (parsed != null) {
          nutrients.add(NutrientInfo(name: name, value: parsed, unit: unit));
        }
      }
    }

    // Intelligence: Check kcal first, if only kJ exists, convert it.
    double? calories;
    dynamic kcal100 = p["nutriments"]?["energy-kcal_100g"] ?? p["nutriments"]?["energy-kcal_serving"];
    dynamic kj100 = p["nutriments"]?["energy-kj_100g"] ?? p["nutriments"]?["energy_100g"];

    if (kcal100 != null) {
      calories = double.tryParse(kcal100.toString());
    } else if (kj100 != null) {
      final kjVal = double.tryParse(kj100.toString());
      if (kjVal != null) calories = kjVal * 0.239; // kJ to kcal conversion
    }
    
    if (calories != null) {
      nutrients.add(NutrientInfo(name: "Calories", value: calories, unit: "kcal"));
    }

    addN("Sugar", p["nutriments"]?["sugars_100g"] ?? p["nutriments"]?["sugars_serving"], "g");
    addN("Fat", p["nutriments"]?["fat_100g"] ?? p["nutriments"]?["fat_serving"], "g");
    addN("Saturated Fat", p["nutriments"]?["saturated-fat_100g"] ?? p["nutriments"]?["saturated-fat_serving"], "g");
    addN("Sodium", p["nutriments"]?["sodium_100g"] ?? p["nutriments"]?["sodium_serving"], "mg");
    addN("Protein", p["nutriments"]?["proteins_100g"] ?? p["nutriments"]?["proteins_serving"], "g");
    addN("Fiber", p["nutriments"]?["fiber_100g"] ?? p["nutriments"]?["fiber_serving"], "g");
    addN("Carbohydrate", p["nutriments"]?["carbohydrates_100g"] ?? p["nutriments"]?["carbohydrates_serving"], "g");
    addN("Salt", p["nutriments"]?["salt_100g"] ?? p["nutriments"]?["salt_serving"], "g");

    // Intelligent Category detection
    String? category;
    final catRaw = (p["categories"] ?? "").toString();
    final catTags = p["categories_tags"] as List?;
    
    if (catRaw.isNotEmpty) {
      category = catRaw.split(',').first.trim();
    } else if (catTags != null && catTags.isNotEmpty) {
      category = catTags.first.toString().replaceAll('en:', '').replaceAll('-', ' ').toUpperCase();
    } else {
      category = p["generic_name"] ?? "General Food";
    }

    List<String> allergens = [];
    if (p["allergens_tags"] is List) {
      allergens = (p["allergens_tags"] as List)
          .map((e) => e.toString().replaceAll('en:', ''))
          .toList();
    }

    return Product(
      id: (p["_id"] ?? p["id"] ?? "").toString(),
      barcode: (p["code"] ?? "").toString(),
      name: (p["product_name"] ?? p["product_name_en"] ?? p["generic_name"] ?? "Unknown Product").toString(),
      brand: (p["brands"] ?? "Unknown Brand").toString(),
      imageUrl: p["image_url"] ?? p["image_front_url"] ?? p["image_small_url"],
      ingredients: (p["ingredients_text"] as String?)
              ?.split(RegExp(r',\s*'))
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          [],
      nutrients: nutrients,
      servingSize: (p["serving_size"] ?? "100 g").toString(),
      allergens: allergens,
      category: category ?? "General Food",
    );
  }

  /// Suggest alternatives within same category
  static Future<List<Product>> alternativesByCategory(String category, {String? fallbackName}) async {
    // If the category is generic or empty, try using the first word of the product name as a fallback.
    String query = category;
    if (query.isEmpty || query.toLowerCase() == "general food" || query.toLowerCase() == "unknown") {
      if (fallbackName != null && fallbackName.isNotEmpty) {
        // e.g. "Coca Cola" -> "Coca"
        query = fallbackName.split(' ').first;
      } else {
        return [];
      }
    }

    // Clean up USDA categories (e.g. "CHOCOLATE & COCOA" -> "CHOCOLATE")
    query = query.split(',').first.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '').trim();
    if (query.contains(' ')) {
      query = query.split(' ').last; // Get the most specific word (e.g. "Carbonated Beverage" -> "Beverage")
    }
    
    if (query.isEmpty) return [];

    // Fetch a larger pool to find better alternatives
    final results = await searchProducts(query, pageSize: 30);
    List<Product> sorted = List.of(results);

    double score(Product p) {
      double sodium = _val(p, "Sodium");
      double sugar = _val(p, "Sugar");
      double fiber = _val(p, "Fiber");
      double protein = _val(p, "Protein");
      double fat = _val(p, "Saturated Fat");
      
      // Better score = Higher fiber/protein, Lower sodium/sugar/saturated fat
      return (fiber * 2 + protein) - (sodium * 0.05 + sugar * 1.5 + fat * 1.2);
    }

    sorted.sort((a, b) => score(b).compareTo(score(a)));
    return sorted.take(8).toList(); // Show more alternatives
  }

  static double _val(Product p, String name) {
    return p.nutrients
        .firstWhere(
          (n) => n.name.toLowerCase() == name.toLowerCase(),
          orElse: () => NutrientInfo(name: name, value: 0, unit: ""),
        )
        .value;
  }

  // -------------------------------
  // ✅ NEW FEATURES FOR WEB SUPPORT
  // -------------------------------

  /// OCR prediction (web) — send image bytes to backend
  static Future<Map<String, dynamic>> ocrPredict(List<int> bytes) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$_backend/ocr-predict'));
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'upload.png'));
      final response = await request.send();
      final resBody = await response.stream.bytesToString();
      return json.decode(resBody) as Map<String, dynamic>;
    } catch (e) {
      return {"error": e.toString()};
    }
  }

  /// Barcode decode (web) — send image bytes to backend
  static Future<Map<String, dynamic>> decodeBarcodeFromImage(List<int> bytes) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$_backend/barcode-decode'));
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'frame.png'));
      final response = await request.send();
      final resBody = await response.stream.bytesToString();
      return json.decode(resBody) as Map<String, dynamic>;
    } catch (e) {
      return {"error": e.toString()};
    }
  }
}
