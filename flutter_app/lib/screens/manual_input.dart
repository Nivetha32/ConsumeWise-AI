import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../services/off_service.dart';
import 'result.dart';

class ManualInputScreen extends StatefulWidget {
  const ManualInputScreen({super.key});

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  final _sugar = TextEditingController(text: "0");
  final _fat = TextEditingController(text: "0");
  final _salt = TextEditingController(text: "0");
  final _energy = TextEditingController(text: "100");
  final _name = TextEditingController(text: "Custom Food");
  
  bool isLoading = false;

  Future<void> _predictManual() async {
    setState(() => isLoading = true);
    final profile = Provider.of<HealthProfileProvider>(context, listen: false).profile;

    try {
      debugPrint("Attempting manual prediction for product: ${_name.text}...");
      final sugarVal = double.tryParse(_sugar.text) ?? 0;
      final fatVal = double.tryParse(_fat.text) ?? 0;
      final saltVal = double.tryParse(_salt.text) ?? 0;
      final energyVal = double.tryParse(_energy.text) ?? 0;

      final result = await ApiService.predictRisk(
        int.tryParse(profile.id) ?? 1, // Fallback to ID 1 if 'default' or non-numeric
        sugarVal,
        fatVal,
        saltVal,
        energyVal,
      );

      if (result != null && result['status'] == 'success') {
        List<Product> alts = [];
        try {
          // If the name is generic, search for category-based alternatives instead
          String searchTerm = _name.text.trim();
          if (searchTerm.toLowerCase() == "custom food" || searchTerm.isEmpty) {
            searchTerm = "Healthy Snacks"; 
          }
          alts = await OpenFoodFactsService.searchProducts(searchTerm, pageSize: 5);
        } catch (_) {}

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ResultScreen(
                predictionData: {
                  "product_name": _name.text.isEmpty ? "Manual Entry" : _name.text.trim(),
                  "nutrition_parsed": {
                    "sugar": sugarVal,
                    "fat": fatVal,
                    "salt": saltVal,
                    "calories": energyVal,
                  },
                  "prediction": result,
                },
                alternatives: alts,
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Backend Error: Ensure it is running at $ApiService.baseUrl"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Connection Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Manual Entry", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0D9488),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Food Details", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            _buildInput("Item Name", _name, "e.g. Rice, Bread", Icons.fastfood_outlined),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildInput("Sugar (g)", _sugar, "0", Icons.opacity)),
                const SizedBox(width: 12),
                Expanded(child: _buildInput("Fat (g)", _fat, "0", Icons.oil_barrel_outlined)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildInput("Salt (g)", _salt, "0", Icons.waves)),
                const SizedBox(width: 12),
                Expanded(child: _buildInput("Energy (kcal)", _energy, "100", Icons.bolt)),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : _predictManual,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("ANALYZE RISK", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller, String hint, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: GoogleFonts.outfit(fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFF14B8A6)),
            hintText: hint,
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}
