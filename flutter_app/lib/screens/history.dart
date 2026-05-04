import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers.dart';
import '../models.dart';
import 'product_details.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> backendScans = [];
  List<Map<String, dynamic>> backendSearches = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _fetchBackendHistory();
  }

  Future<void> _fetchBackendHistory() async {
    if (!mounted) return;
    setState(() => loading = true);

    final baseUrl = kIsWeb ? "http://127.0.0.1:8000" : "http://10.0.2.2:8000";
    final userId = 1;

    try {
      final scansUrl = Uri.parse("$baseUrl/scans/$userId");
      final searchesUrl = Uri.parse("$baseUrl/searches/$userId");

      final scansRes = await http.get(scansUrl);
      final searchesRes = await http.get(searchesUrl);

      if (scansRes.statusCode == 200) {
        backendScans = List<Map<String, dynamic>>.from(json.decode(scansRes.body));
      }
      if (searchesRes.statusCode == 200) {
        backendSearches = List<Map<String, dynamic>>.from(json.decode(searchesRes.body));
      }
    } catch (e) {
      debugPrint("Failed to fetch history: $e");
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Color _riskColor(String level) {
    switch (level.toLowerCase()) {
      case "low":
        return const Color(0xFF10B981);
      case "medium":
        return const Color(0xFFF59E0B);
      case "high":
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }

  IconData _riskIcon(String level) {
    switch (level.toLowerCase()) {
      case "low":
        return Icons.check_circle;
      case "medium":
        return Icons.warning_amber_rounded;
      case "high":
        return Icons.dangerous;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final localHistory = context.watch<ScanHistoryProvider>();
    final hasAny = backendScans.isNotEmpty || backendSearches.isNotEmpty || localHistory.scans.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Scan History", style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFF14B8A6),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (localHistory.scans.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: "Clear Local History",
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text("Clear History", style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                    content: const Text("Are you sure you want to clear all local scan history?"),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
                      TextButton(
                        onPressed: () {
                          localHistory.clear();
                          Navigator.pop(ctx);
                        },
                        child: const Text("Clear", style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF14B8A6)))
          : !hasAny
              ? _emptyState()
              : RefreshIndicator(
                  onRefresh: _fetchBackendHistory,
                  color: const Color(0xFF14B8A6),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // ── Local Scans (In-App) ──
                      if (localHistory.scans.isNotEmpty) ...[
                        _sectionHeader("Recent Scans", Icons.history, localHistory.scans.length),
                        const SizedBox(height: 8),
                        ...localHistory.scans.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final s = entry.value;
                          final level = s.riskAssessment.level;
                          final color = level == RiskLevel.low
                              ? const Color(0xFF10B981)
                              : level == RiskLevel.medium
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFEF4444);

                          return Dismissible(
                            key: Key("local_$idx"),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.red.shade100,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.delete, color: Colors.red),
                            ),
                            onDismissed: (_) => localHistory.removeAt(idx),
                            child: Card(
                              elevation: 2,
                              shadowColor: Colors.black12,
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.fastfood, color: color),
                                ),
                                title: Text(
                                  s.product.name,
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  "${s.product.brand} • ${_formatDate(s.scannedAt)}",
                                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    level.name.toUpperCase(),
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailsScreen(
                                        product: s.product,
                                        risk: s.riskAssessment,
                                        alternatives: const [],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 20),
                      ],

                      // ── Backend Scans ──
                      if (backendScans.isNotEmpty) ...[
                        _sectionHeader("Server Scans", Icons.cloud_done, backendScans.length),
                        const SizedBox(height: 8),
                        ...backendScans.map((s) {
                          final risk = (s['risk_level'] ?? 'low').toString();
                          return Card(
                            elevation: 1,
                            shadowColor: Colors.black12,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: _riskColor(risk).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(_riskIcon(risk), color: _riskColor(risk)),
                              ),
                              title: Text(
                                "Barcode: ${s['product_barcode'] ?? 'Unknown'}",
                                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                "Scanned: ${s['scanned_at'] ?? 'N/A'}",
                                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _riskColor(risk),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  risk.toUpperCase(),
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 20),
                      ],

                      // ── Backend Searches ──
                      if (backendSearches.isNotEmpty) ...[
                        _sectionHeader("Search History", Icons.search, backendSearches.length),
                        const SizedBox(height: 8),
                        ...backendSearches.map((s) => Card(
                          elevation: 1,
                          shadowColor: Colors.black12,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFF14B8A6).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.search, color: Color(0xFF14B8A6)),
                            ),
                            title: Text(
                              "Query: ${s['query'] ?? 'N/A'}",
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            subtitle: Text(
                              "Searched: ${s['searched_at'] ?? 'N/A'}",
                              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ),
                        )),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, int count) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF14B8A6), size: 20),
        const SizedBox(width: 8),
        Text(title, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF14B8A6).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            "$count",
            style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF14B8A6), fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF14B8A6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.history, size: 40, color: Color(0xFF14B8A6)),
          ),
          const SizedBox(height: 16),
          Text(
            "No scan history yet",
            style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            "Scan a product to see your history here",
            style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return "${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m";
  }
}
