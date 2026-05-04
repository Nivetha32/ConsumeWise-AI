import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../services/risk_engine.dart';
import '../services/off_service.dart';
import '../providers.dart';

// ── Source Detection Helper ─────────────────────────────────────────────
bool _isUsdaProduct(Product p) => RegExp(r'^\d{6,8}$').hasMatch(p.barcode.trim());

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
        Icon(usda ? Icons.science_outlined : Icons.public, color: Colors.white, size: 11),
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

class ProductDetailsScreen extends StatelessWidget {
  final Product product;
  final RiskAssessment risk;
  final List<Product> alternatives;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.risk,
    required this.alternatives,
  });

  Color get _riskColor {
    switch (risk.level) {
      case RiskLevel.high:
        return const Color(0xFFEF4444);
      case RiskLevel.medium:
        return const Color(0xFFF59E0B);
      case RiskLevel.low:
        return const Color(0xFF10B981);
    }
  }

  Color get _riskBg {
    switch (risk.level) {
      case RiskLevel.high:
        return const Color(0xFFFEF2F2);
      case RiskLevel.medium:
        return const Color(0xFFFFFBEB);
      case RiskLevel.low:
        return const Color(0xFFECFDF5);
    }
  }

  String get _riskEmoji {
    switch (risk.level) {
      case RiskLevel.high:
        return "🔴";
      case RiskLevel.medium:
        return "🟡";
      case RiskLevel.low:
        return "🟢";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Collapsing App Bar
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: _riskColor,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_riskColor, _riskColor.withOpacity(0.7)],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 30),
                        Text(
                          _riskEmoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "${risk.level.name.toUpperCase()} RISK",
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "AI Score: ${risk.score.toStringAsFixed(0)} / 100",
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Info Card
                  _buildProductInfoCard(),
                  const SizedBox(height: 16),

                  // Risk Summary
                  _buildSummaryCard(),
                  const SizedBox(height: 16),

                  // Nutrition Pie Chart
                  _buildNutritionChart(),
                  const SizedBox(height: 16),

                  // AI Explanation (SHAP)
                  _buildShapExplanation(),
                  const SizedBox(height: 16),

                  // Warnings
                  if (risk.warnings.isNotEmpty) ...[
                    _buildWarnings(),
                    const SizedBox(height: 16),
                  ],

                  // Recommendations
                  if (risk.recommendations.isNotEmpty) ...[
                    _buildRecommendations(),
                    const SizedBox(height: 16),
                  ],

                  // Nutrient Table
                  _buildNutrientTable(),
                  const SizedBox(height: 16),

                  // Healthier Alternatives
                  if (alternatives.isNotEmpty) ...[
                    _buildAlternatives(context),
                    const SizedBox(height: 16),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Product Info Card ────────────────────────────────
  Widget _buildProductInfoCard() {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Product Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 80,
                height: 80,
                color: Colors.grey.shade100,
                child: product.imageUrl != null
                    ? Image.network(
                        product.imageUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) => const Icon(Icons.inventory_2, size: 40, color: Colors.grey),
                      )
                    : const Icon(Icons.inventory_2, size: 40, color: Colors.grey),
              ),
            ),
            const SizedBox(width: 16),
            // Product Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.brand,
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Serving: ${product.servingSize.isNotEmpty ? product.servingSize : '100g'}",
                    style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 8),
                  _buildSourceBadge(product, fontSize: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Summary Card ────────────────────────────────
  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _riskBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _riskColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: _riskColor, size: 20),
              const SizedBox(width: 8),
              Text(
                "AI Analysis Summary",
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _riskColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            risk.summary,
            style: GoogleFonts.outfit(fontSize: 14, height: 1.6, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  // ─── Nutrition Pie Chart ────────────────────────────────
  Widget _buildNutritionChart() {
    final sugar = _nutVal("Sugar");
    final fat = _nutVal("Fat") + _nutVal("Saturated Fat");
    final protein = _nutVal("Protein");
    final fiber = _nutVal("Fiber");
    final sodium = _nutVal("Sodium") / 100; // scale down for chart

    final total = sugar + fat + protein + fiber + sodium;
    if (total == 0) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Nutrition Breakdown",
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              "Per 100g serving — visual distribution of key nutrients.",
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 35,
                        sections: [
                          if (sugar > 0)
                            PieChartSectionData(
                              color: const Color(0xFFEC4899),
                              value: sugar,
                              title: '${sugar.toStringAsFixed(1)}g',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          if (fat > 0)
                            PieChartSectionData(
                              color: const Color(0xFFF59E0B),
                              value: fat,
                              title: '${fat.toStringAsFixed(1)}g',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          if (protein > 0)
                            PieChartSectionData(
                              color: const Color(0xFF3B82F6),
                              value: protein,
                              title: '${protein.toStringAsFixed(1)}g',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          if (fiber > 0)
                            PieChartSectionData(
                              color: const Color(0xFF10B981),
                              value: fiber,
                              title: '${fiber.toStringAsFixed(1)}g',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          if (sodium > 0)
                            PieChartSectionData(
                              color: const Color(0xFF8B5CF6),
                              value: sodium,
                              title: '${(sodium * 100).toStringAsFixed(0)}mg',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Legend
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legendItem("Sugar", const Color(0xFFEC4899)),
                      _legendItem("Fat", const Color(0xFFF59E0B)),
                      _legendItem("Protein", const Color(0xFF3B82F6)),
                      _legendItem("Fiber", const Color(0xFF10B981)),
                      _legendItem("Sodium", const Color(0xFF8B5CF6)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  // ─── SHAP Explanation ────────────────────────────────
  Widget _buildShapExplanation() {
    final shapItems = risk.shapContributions.where((s) => s.contribution.abs() > 0.01).toList();
    shapItems.sort((a, b) => b.contribution.abs().compareTo(a.contribution.abs()));

    if (shapItems.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology, color: Color(0xFF14B8A6), size: 22),
                const SizedBox(width: 8),
                Text(
                  "AI Explanation (SHAP Analysis)",
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Each bar shows how much a nutrient pushed the risk score up (red) or down (green).",
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ...shapItems.take(5).map((s) {
              final isPositive = s.contribution >= 0;
              final barColor = isPositive ? const Color(0xFFEF4444) : const Color(0xFF10B981);
              final barValue = s.contribution.abs().clamp(0.0, 1.0);
              final impactLabel = isPositive ? "Increases risk" : "Decreases risk";

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.ingredient,
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: barColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            impactLabel,
                            style: GoogleFonts.outfit(fontSize: 10, color: barColor, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: barValue,
                        backgroundColor: Colors.grey.shade200,
                        color: barColor,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.explanation,
                      style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, height: 1.4),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ─── Warnings ────────────────────────────────
  Widget _buildWarnings() {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      color: const Color(0xFFFEF2F2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 22),
                const SizedBox(width: 8),
                Text(
                  "Health Warnings",
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFFDC2626)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...risk.warnings.map((w) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("⚠️ ", style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Text(
                      w,
                      style: GoogleFonts.outfit(fontSize: 13, color: Colors.red.shade800, height: 1.4),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  // ─── Recommendations ────────────────────────────────
  Widget _buildRecommendations() {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      color: const Color(0xFFECFDF5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, color: Color(0xFF10B981), size: 22),
                const SizedBox(width: 8),
                Text(
                  "Personalized Recommendations",
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF059669)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...risk.recommendations.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("✅ ", style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Text(
                      r,
                      style: GoogleFonts.outfit(fontSize: 13, color: Colors.green.shade800, height: 1.4),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  // ─── Nutrient Table ────────────────────────────────
  Widget _buildNutrientTable() {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Detailed Nutrition Facts",
              style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              "Values per 100g serving",
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14B8A6).withOpacity(0.08),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Nutrient", style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text("Amount", style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                  ),
                  // Rows
                  ...product.nutrients.map((n) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(n.name, style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87)),
                        Text(
                          "${n.value.toStringAsFixed(1)} ${n.unit}",
                          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Healthier Alternatives ────────────────────────────────
  Widget _buildAlternatives(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Healthier Alternatives",
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700),
              ),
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
                              _buildSourceBadge(alt),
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

  double _nutVal(String name) {
    final n = product.nutrients.firstWhere(
      (n) => n.name.toLowerCase().contains(name.toLowerCase()),
      orElse: () => NutrientInfo(name: name, value: 0, unit: "g"),
    );
    return n.value;
  }
}