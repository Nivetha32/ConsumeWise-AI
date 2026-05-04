import 'package:flutter/material.dart';
import 'models.dart';

class ScanHistoryProvider extends ChangeNotifier {
  final List<ScanResult> _history = [];
  List<ScanResult> get scans => _history;

  void addScan(ScanResult scan, HealthProfile profile) {
    // We create a local variable for the risk assessment
    RiskAssessment finalRisk = scan.riskAssessment;

    bool hasSugar = scan.product.nutrients.any((n) => 
      n.name.toLowerCase().contains('sugar') && n.value > 5
    );
    
    // PERSONALIZED LOGIC
    if ((profile.hasDiabetes ?? false) && hasSugar) {
      finalRisk = RiskAssessment(
        level: RiskLevel.high,
        score: 95.0,
        summary: "CRITICAL: High sugar detected for your diabetic profile.",
        warnings: ["Dangerous Sugar Level"],
        recommendations: ["Avoid this product"],
        shapContributions: [],
      );
    }

    // Since ScanResult might have final fields, we create a NEW instance with the updated risk
    final updatedScan = ScanResult(
      id: scan.id,
      product: scan.product,
      riskAssessment: finalRisk, // Using the updated risk
      scannedAt: scan.scannedAt,
      healthProfileId: scan.healthProfileId,
    );

    _history.insert(0, updatedScan);
    notifyListeners();
  }

  // FIXED: Added the missing removeAt method for the History Screen
  void removeAt(int index) {
    if (index >= 0 && index < _history.length) {
      _history.removeAt(index);
      notifyListeners();
    }
  }

  void clear() {
    _history.clear();
    notifyListeners();
  }
  
  double averageRisk() {
    if (_history.isEmpty) return 0.0;
    double total = _history.fold(0.0, (sum, item) => sum + item.riskAssessment.score);
    return total / _history.length;
  }

  Future<void> load() async {}
}

class HealthProfileProvider extends ChangeNotifier {
  // FIXED: Using 'Gender.other' instead of "Other" string
  HealthProfile profile = HealthProfile(
    id: "user_innovation_day", 
    hasDiabetes: false,
    age: 25,
    gender: Gender.other, // Fixed the Enum error here
  );

  void update(void Function(HealthProfile) updater) {
    updater(profile);
    notifyListeners();
  }

  void updateProfile(HealthProfile newProfile) {
    profile = newProfile;
    notifyListeners();
  }

  Future<void> save() async {
    notifyListeners();
  }

  Future<void> load() async {}
}

class BottomNavController extends ChangeNotifier {
  int _index = 0;
  int get index => _index;
  void setIndex(int i) {
    _index = i;
    notifyListeners();
  }
}