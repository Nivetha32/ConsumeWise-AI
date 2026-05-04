import 'package:flutter/material.dart';
import '../models.dart';

class ResultCard extends StatelessWidget {
  final RiskAssessment risk;

  const ResultCard({super.key, required this.risk});

  Color _levelColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.low:
        return Colors.green.shade600;
      case RiskLevel.medium:
        return Colors.orange.shade700;
      case RiskLevel.high:
        return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Risk Level Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                  decoration: BoxDecoration(
                    color: _levelColor(risk.level),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    risk.level.name.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  "Score: ${risk.score.toStringAsFixed(1)} / 100",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Summary
            Text(
              risk.summary,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),

            const SizedBox(height: 12),

            // Warnings
            if (risk.warnings.isNotEmpty) ...[
              const Text("⚠️ Warnings:",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: risk.warnings
                    .map((w) => Text("• $w",
                        style: const TextStyle(color: Colors.red)))
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],

            // Recommendations
            const Text("✅ Recommendations:",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: risk.recommendations
                  .map((r) => Text("• $r",
                      style: const TextStyle(color: Colors.black87)))
                  .toList(),
            ),

            const SizedBox(height: 12),

            // SHAP Contributions (optional summary)
            const Text("📊 Key Factors:",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: risk.shapContributions.map((c) {
                final sign = c.contribution >= 0 ? "+" : "-";
                return Text(
                  "$sign ${c.ingredient}: ${c.explanation}",
                  style: TextStyle(
                    color: c.contribution >= 0
                        ? Colors.red.shade700
                        : Colors.green.shade700,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
