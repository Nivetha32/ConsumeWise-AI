import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers.dart';
import '../models.dart';
import 'history.dart';
import 'product_details.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = context.watch<ScanHistoryProvider>();
    final avg = history.averageRisk();
    const primaryTeal = Color(0xFF14B8A6);
    const secondaryTeal = Color(0xFF0D9488);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          "ConsumeWise",
          style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 22),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. PREMIUM HERO CARD ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primaryTeal, secondaryTeal],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: primaryTeal.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${_greeting()} 👋",
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Your AI Health Insights",
                    style: GoogleFonts.outfit(
                      fontSize: 26, 
                      fontWeight: FontWeight.w800, 
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // AI Insight Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _aiInsight(avg),
                            style: GoogleFonts.outfit(
                              fontSize: 13, 
                              color: Colors.white, 
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ── 2. QUICK ACTIONS ──
            Row(
              children: [
                Expanded(
                  child: _quickAction(
                    context,
                    icon: Icons.qr_code_scanner_rounded,
                    label: "Scan Product",
                    color: primaryTeal,
                    onTap: () => context.read<BottomNavController>().setIndex(1),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _quickAction(
                    context,
                    icon: Icons.edit_document,
                    label: "Manual Entry",
                    color: const Color(0xFF6366F1),
                    onTap: () => context.read<BottomNavController>().setIndex(1),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // ── 3. HORIZONTAL RECENT (TOP RATED) ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Top Recommendations",
                  style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text("See All", style: GoogleFonts.outfit(color: primaryTeal, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: history.scans.isEmpty 
                ? _emptyHorizontal()
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: history.scans.length.clamp(0, 5),
                    itemBuilder: (context, i) => _horizontalItem(context, history.scans[i]),
                  ),
            ),

            const SizedBox(height: 32),

            // ── 4. VERTICAL RECENT LIST ──
            Text(
              "Recent Activities",
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            if (history.scans.isEmpty)
              _emptyVertical()
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: history.scans.length.clamp(0, 10),
                itemBuilder: (context, i) => _verticalItem(context, history.scans[i]),
              ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─── Component Helpers ───

  Widget _emptyHorizontal() {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Center(
        child: Text("Scan to see tips", style: GoogleFonts.outfit(color: Colors.grey, fontSize: 12)),
      ),
    );
  }

  Widget _horizontalItem(BuildContext context, ScanResult s) {
    final color = _riskColor(s.riskAssessment.level);
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Text(s.riskAssessment.level.name.toUpperCase(), style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
          ),
          const SizedBox(height: 12),
          Text(s.product.name, style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(s.product.brand, style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey), maxLines: 1),
        ],
      ),
    );
  }

  Widget _verticalItem(BuildContext context, ScanResult s) {
    final color = _riskColor(s.riskAssessment.level);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.inventory_2_outlined, color: color, size: 24),
        ),
        title: Text(s.product.name, style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
        subtitle: Text("${s.product.brand} • ${_fmtDate(s.scannedAt)}", style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
        trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: s.product, risk: s.riskAssessment, alternatives: const [])));
        },
      ),
    );
  }

  Widget _emptyVertical() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        children: [
          Icon(Icons.query_stats, color: Colors.grey.shade300, size: 64),
          const SizedBox(height: 16),
          Text("Dashboard Empty", style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 8),
          Text("Your analyzed products will appear here.", textAlign: TextAlign.center, style: GoogleFonts.outfit(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Color _riskColor(RiskLevel level) {
    if (level == RiskLevel.low) return const Color(0xFF10B981);
    if (level == RiskLevel.medium) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  // ── Helpers ──
  Widget _quickAction(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _statWidget(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }

  Widget _actionCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required String buttonText, required VoidCallback onPressed}) {
    return Card(
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF14B8A6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF14B8A6)),
          ),
          title: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Text(subtitle, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
          trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
        ),
      ),
    );
  }

  Color _riskColorForText(double avg) {
    if (avg == 0) return Colors.grey;
    if (avg < 33) return const Color(0xFF10B981);
    if (avg < 66) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _fmtDate(DateTime dt) => "${dt.day}/${dt.month}/${dt.year}";

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good morning";
    if (hour < 17) return "Good afternoon";
    return "Good evening";
  }

  String _aiInsight(double avgRisk) {
    if (avgRisk == 0) {
      return "Start scanning products to get personalized AI nutrition insights.";
    } else if (avgRisk < 33) {
      return "Great choices! Your recent food scans look healthy overall.";
    } else if (avgRisk < 66) {
      return "Mixed results detected. Watch sugar and sodium intake.";
    } else {
      return "High risk trend detected. Try healthier alternatives.";
    }
  }
}
