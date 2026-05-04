import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../services/off_service.dart';
import '../models.dart';
import '../providers.dart';
import 'product_details.dart';

class NutritionLiveScanner extends StatefulWidget {
  const NutritionLiveScanner({super.key});

  @override
  State<NutritionLiveScanner> createState() => _NutritionLiveScannerState();
}

class _NutritionLiveScannerState extends State<NutritionLiveScanner> {
  CameraController? _controller;
  XFile? _capturedImage;
  bool isAnalysing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    _controller = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await _controller!.initialize();
    setState(() {});
  }

  // 📸 STEP 1 — CAPTURE ONLY
  Future<void> _captureImage() async {
    if (!_controller!.value.isInitialized) return;

    final image = await _controller!.takePicture();

    setState(() {
      _capturedImage = image; // IMAGE IS STORED HERE
    });
  }

  // 🧠 STEP 2 — ANALYZE ONLY WHEN USER CONFIRMS
  Future<void> _analyseImage() async {
    if (_capturedImage == null) return; // 🚫 HARD STOP

    setState(() => isAnalysing = true);

    final bytes = await File(_capturedImage!.path).readAsBytes();
    final res = await OpenFoodFactsService.ocrPredict(bytes);

    final product = Product.fromJson(res['product']);
    final risk = RiskAssessment.fromJson(res['risk']);
    final alternatives =
        await OpenFoodFactsService.alternativesByCategory(product.category ?? "");

    setState(() => isAnalysing = false);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(
          product: product,
          risk: risk,
          alternatives: alternatives,
        ),
      ),
    );
  }

  void _reset() {
    setState(() {
      _capturedImage = null;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Live Nutrition Scanner")),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                // 🔴 SHOW CAMERA OR CAPTURED IMAGE
                _capturedImage == null
                    ? CameraPreview(_controller!)
                    : Image.file(
                        File(_capturedImage!.path),
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),

                // 🟩 ALIGNMENT BOX
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 280,
                    height: 180,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.teal, width: 2),
                    ),
                  ),
                ),

                if (isAnalysing)
                  Container(
                    color: Colors.black45,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),

          // 🔘 BUTTONS (VERY IMPORTANT)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _capturedImage == null
                        ? _captureImage
                        : _analyseImage,
                    child: Text(
                      _capturedImage == null ? "CAPTURE" : "ANALYZE",
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (_capturedImage != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _reset,
                      child: const Text("RESET"),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
