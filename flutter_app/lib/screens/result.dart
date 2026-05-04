import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers.dart';
import '../services/risk_engine.dart';
import '../services/off_service.dart';
import 'product_details.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> predictionData;
  final List<Product> alternatives;

  const ResultScreen({
    super.key, 
    required this.predictionData,
    this.alternatives = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (predictionData['prediction'] == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: const Center(child: Text("Could not retrieve prediction data.")),
      );
    }

    final data = predictionData['prediction'];
    final riskLevel = data['risk_level'] ?? "Unknown";
    final nutrition = predictionData['nutrition_parsed'] ?? {};
    final healthAdjustments = data['health_profile_adjustments'] ?? [];
    final aiRecommendations = data['recommendations'] ?? [];
    final shapImportance = data['shap_importance'] ?? {};

    Color riskColor = const Color(0xFF10B981); // Low
    if (riskLevel == 'Medium') riskColor = const Color(0xFFF59E0B);
    if (riskLevel == 'High') riskColor = const Color(0xFFEF4444);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(predictionData['product_name'] ?? 'Scan Result', 
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        backgroundColor: riskColor,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ── 1. PREMIUM RISK HEADER ──
            _buildHeroHeader(riskLevel, riskColor),

            const SizedBox(height: 12),

            // ── 2. ALERT BOX ──
            if (healthAdjustments.isNotEmpty)
              _buildAlertBox(healthAdjustments),

            // ── 3. NUTRITION VISUALIZATION ──
            _buildNutritionSection(nutrition),

            // ── 4. AI EXPLANATION (SHAP) ──
            _buildShapSection(riskLevel, shapImportance, nutrition),

            // ── 5. AI RECOMMENDATIONS ──
            if (aiRecommendations.isNotEmpty)
              _buildRecommendationsSection(aiRecommendations),

            // ── 6. HEALTHIER ALTERNATIVES ──
            if (alternatives.isNotEmpty)
              _buildAlternativesSection(context, alternatives),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(String level, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        children: [
          Text(
            "DIETARY RISK ASSESSMENT",
            style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13, letterSpacing: 2, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            level.toUpperCase(),
            style: GoogleFonts.outfit(
              fontSize: 54, 
              fontWeight: FontWeight.w900, 
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(
                  "Scanned with AI Intelligence",
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertBox(List healthAdjustments) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.health_and_safety, color: Color(0xFFEF4444), size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              healthAdjustments.join(" "),
              style: GoogleFonts.outfit(color: const Color(0xFF991B1B), fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionSection(Map nutrition) {
    final sugar = (nutrition['sugar'] ?? 0).toDouble();
    final fat = (nutrition['fat'] ?? 0).toDouble();
    final salt = (nutrition['salt'] ?? 0).toDouble();
    final calories = (nutrition['calories'] ?? 0).toDouble();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle("Nutrition Profile", Icons.pie_chart_outline),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 1,
                child: SizedBox(
                  height: 150,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 4,
                      centerSpaceRadius: 30,
                      sections: [
                        PieChartSectionData(color: const Color(0xFFEC4899), value: sugar, title: '', radius: 25),
                        PieChartSectionData(color: const Color(0xFFF59E0B), value: fat, title: '', radius: 25),
                        PieChartSectionData(color: const Color(0xFF3B82F6), value: salt * 10, title: '', radius: 25),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    _nutRow("Sugar", "${sugar}g", const Color(0xFFEC4899)),
                    _nutRow("Fat", "${fat}g", const Color(0xFFF59E0B)),
                    _nutRow("Salt", "${salt}g", const Color(0xFF3B82F6)),
                    _nutRow("Energy", "${calories.toInt()}kcal", Colors.grey),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nutRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.outfit(fontSize: 14, color: Colors.black54)),
            ],
          ),
          Text(value, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildShapSection(String level, Map shapImportance, Map nutrition) {
    if (shapImportance.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle("AI Risk Factors", Icons.psychology),
          const SizedBox(height: 8),
          Text(
            "Why the AI predicted $level risk:",
            style: GoogleFonts.outfit(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ...shapImportance.entries.map((e) {
            String nutrientKey = e.key;
            double impact = (e.value as num).toDouble();
            
            // Check if the user actually provided a value for this nutrient
            // Map common SHAP keys to nutrition dictionary keys
            String lookupKey = nutrientKey.toLowerCase().replaceAll(' (kcal)', '');
            if (lookupKey == "energy") lookupKey = "calories";
            
            final actualValue = nutrition[lookupKey] ?? 0;
            
            // FILTER: If the user didn't enter this (it's 0) OR the impact is tiny, hide it.
            if (actualValue == 0 || impact < 0.001) return const SizedBox.shrink(); 
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(nutrientKey, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text("${(impact * 100).toStringAsFixed(1)}% Contribution", 
                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: impact.clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      color: Colors.blueAccent,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection(List recommendations) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF10B981), Color(0xFF0D9488)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tips_and_updates, color: Colors.white, size: 24),
                const SizedBox(width: 8),
                Text("Health Coach Advice", 
                  style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 16),
            ...recommendations.map((rec) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, color: Colors.white70, size: 16),
                  const SizedBox(width: 10),
                  Expanded(child: Text(rec, style: GoogleFonts.outfit(color: Colors.white, fontSize: 14, height: 1.4))),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  // Detect data source: USDA FDC IDs are purely numeric & 6-8 digits
  static bool _isUsdaProduct(Product p) {
    return RegExp(r'^\d{6,8}$').hasMatch(p.barcode.trim());
  }

  Widget _buildSourceBadge(Product p, {double fontSize = 9}) {
    final usda = _isUsdaProduct(p);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: usda
              ? [const Color(0xFF1D4ED8), const Color(0xFF3B82F6)]
              : [const Color(0xFF059669), const Color(0xFF10B981)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(usda ? Icons.science_outlined : Icons.public, color: Colors.white, size: 10),
          const SizedBox(width: 4),
          Text(
            usda ? 'USDA FoodData' : 'Open Food Facts',
            style: GoogleFonts.outfit(
              color: Colors.white, fontSize: fontSize,
              fontWeight: FontWeight.w700, letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlternativesSection(BuildContext context, List<Product> alternatives) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle("Healthier Alternatives", Icons.eco),
              const SizedBox(height: 4),
              Text(
                "We found ${alternatives.length} similar products with lower risk scores.",
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 260,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20),
            itemCount: alternatives.length,
            itemBuilder: (context, index) {
              final alt = alternatives[index];
              
              // Pick an emoji based on category for fallback
              final catLower = (alt.category ?? "").toLowerCase();
              String fallbackEmoji = "🥗";
              if (catLower.contains("beverage") || catLower.contains("drink") || catLower.contains("cola")) fallbackEmoji = "🥤";
              else if (catLower.contains("chocolate") || catLower.contains("candy") || catLower.contains("sweet")) fallbackEmoji = "🍫";
              else if (catLower.contains("bread") || catLower.contains("cereal") || catLower.contains("grain")) fallbackEmoji = "🍞";
              else if (catLower.contains("dairy") || catLower.contains("milk") || catLower.contains("cheese")) fallbackEmoji = "🧀";
              else if (catLower.contains("fruit")) fallbackEmoji = "🍎";
              else if (catLower.contains("snack") || catLower.contains("chip") || catLower.contains("crisp")) fallbackEmoji = "🍿";
              else if (catLower.contains("meat") || catLower.contains("chicken") || catLower.contains("fish")) fallbackEmoji = "🍗";

              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  final profile = Provider.of<HealthProfileProvider>(context, listen: false).profile;
                  final newRisk = RiskEngine.assess(alt, profile);
                  final nextAlts = await OpenFoodFactsService.alternativesByCategory(alt.category ?? "General", fallbackName: alt.name);
                  if (context.mounted) {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => ProductDetailsScreen(product: alt, risk: newRisk, alternatives: nextAlts),
                    ));
                  }
                },
                child: Container(
                  width: 150,
                  margin: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── IMAGE / FALLBACK ──
                      ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                        ),
                        child: Container(
                          height: 110,
                          color: Colors.grey.shade50,
                          child: alt.imageUrl != null && alt.imageUrl!.isNotEmpty
                              ? Image.network(
                                  alt.imageUrl!,
                                  fit: BoxFit.contain,
                                  loadingBuilder: (ctx, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: const Color(0xFF14B8A6),
                                        value: loadingProgress.expectedTotalBytes != null
                                            ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                            : null,
                                      ),
                                    );
                                  },
                                  errorBuilder: (c, e, s) => Center(
                                    child: Text(fallbackEmoji, style: const TextStyle(fontSize: 48)),
                                  ),
                                )
                              : Center(
                                  child: Text(fallbackEmoji, style: const TextStyle(fontSize: 48)),
                                ),
                        ),
                      ),
                      // ── PRODUCT NAME + BRAND ──
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                alt.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700, height: 1.3),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                alt.brand,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(fontSize: 10, color: Colors.grey.shade500),
                              ),
                              const SizedBox(height: 4),
                              _buildSourceBadge(alt, fontSize: 8),
                            ],
                          ),
                        ),
                      ),
                      // ── VIEW DETAILS BUTTON ──
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
                          ),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(17),
                            bottomRight: Radius.circular(17),
                          ),
                        ),
                        child: Text(
                          "VIEW DETAILS",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF14B8A6), size: 22),
        const SizedBox(width: 10),
        Text(title, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }
}
