import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/off_service.dart';
import '../services/risk_engine.dart';
import '../models.dart';
import 'product_details.dart';
import 'package:provider/provider.dart';
import '../providers.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});
  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  String? _lastBarcode;

  Future<void> _onDetect(BarcodeCapture capture) async {
    final bc = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
    if (bc != null && bc != _lastBarcode) {
      _lastBarcode = bc;
      final product = await OpenFoodFactsService.fetchByBarcode(bc);
      if (product != null) {
        final risk = RiskEngine.assess(product, context.read<HealthProfileProvider>().profile);
        final alts = await OpenFoodFactsService.alternativesByCategory(product.category ?? "");
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: product, risk: risk, alternatives: alts),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("❌ Product not found for this barcode.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Barcode Scanner")),
      body: MobileScanner(
        controller: _scannerController,
        onDetect: _onDetect,
      ),
    );
  }
}
