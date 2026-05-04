import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:provider/provider.dart';
import '../services/off_service.dart';
import '../services/risk_engine.dart';
import '../models.dart';
import '../providers.dart';
import 'product_details.dart';

class UploadLabelScreen extends StatefulWidget {
  const UploadLabelScreen({super.key});
  @override
  State<UploadLabelScreen> createState() => _UploadLabelScreenState();
}

class _UploadLabelScreenState extends State<UploadLabelScreen> {
  bool isAnalysing = false;
  String _ocrText = "";

  Future<void> _pickImageAndOCR() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() => isAnalysing = true);
        final res = await OpenFoodFactsService.ocrPredict(bytes);
        setState(() => isAnalysing = false);
        final product = Product.fromJson(res['product']);
        final risk = RiskAssessment.fromJson(res['risk']);
        final alts = await OpenFoodFactsService.alternativesByCategory(product.category ?? "");
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: product, risk: risk, alternatives: alts),
          ),
        );
      } else {
        final inputImage = InputImage.fromFile(File(picked.path));
        final textRecognizer = GoogleMlKit.vision.textRecognizer();
        final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
        await textRecognizer.close();

        _ocrText = recognizedText.text.trim();
        if (_ocrText.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("No text detected. Try a clearer image.")),
          );
          return;
        }

        final product = Product(
          id: "ocr-${DateTime.now().millisecondsSinceEpoch}",
          barcode: "ocr-${DateTime.now().millisecondsSinceEpoch}",
          name: "OCR Parsed Product",
          brand: "Unknown",
          imageUrl: null,
          ingredients: _ocrText.split(RegExp(r'[,\n]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
          nutrients: [],
          servingSize: "",
          allergens: [],
          category: null,
        );

        final risk = RiskEngine.assess(product, context.read<HealthProfileProvider>().profile);
        final alts = await OpenFoodFactsService.alternativesByCategory(product.category ?? "");
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: product, risk: risk, alternatives: alts),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("OCR failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Nutrition Label")),
      body: Center(
        child: isAnalysing
            ? const CircularProgressIndicator()
            : ElevatedButton.icon(
                onPressed: _pickImageAndOCR,
                icon: const Icon(Icons.photo_library),
                label: const Text("Upload Label"),
              ),
      ),
    );
  }
}
