import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../models.dart'; 
import '../providers.dart';
import '../services/off_service.dart';
import '../services/risk_engine.dart';
import 'manual_input.dart';
import 'product_details.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _searchController = TextEditingController();
  final _barcodeController = TextEditingController();
  CameraController? _camera;
  
  bool showCamera = false;
  bool searching = false;
  bool cameraInitializing = false;
  List<Product> searchResults = [];
  Timer? _debounce;

  static String get _baseUrl => kIsWeb ? "http://127.0.0.1:8000" : "http://10.0.2.2:8000";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _searchController.dispose();
    _barcodeController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_camera == null || !_camera!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _camera?.dispose();
    }
  }

  // ─── 1. SEARCH BY NAME ─────────────────────────────────
  void onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (q.trim().isEmpty) {
        if (mounted) setState(() => searchResults = []);
        return;
      }
      if (mounted) setState(() => searching = true);
      try {
        final data = await OpenFoodFactsService.searchProducts(q.trim());
        if (mounted) {
          setState(() {
            searchResults = data;
            searching = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => searching = false);
      }
    });
  }

  // ─── 2. MANUAL BARCODE SEARCH ─────────────────────────────
  Future<void> _searchByBarcode(String code) async {
    if (code.isEmpty) return;
    setState(() => searching = true);
    try {
      final product = await OpenFoodFactsService.fetchByBarcode(code);
      if (mounted) {
        setState(() {
          searchResults = product != null ? [product] : [];
          searching = false;
        });
      }
      
      if (product == null && code.length >= 8) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.search_off, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text("Product not found in database.", style: GoogleFonts.outfit()),
                ],
              ),
              duration: const Duration(seconds: 2),
              backgroundColor: const Color(0xFFF59E0B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => searching = false);
      _showError("Barcode lookup failed.");
    }
  }

  // ─── 3. OCR UPLOAD & ANALYZE ────────────────────────────
  Future<void> _uploadAndAnalyze(XFile imageFile) async {
    _showLoadingDialog("AI Analyzing Nutrition Label...");
    
    try {
      var request = http.MultipartRequest(
        'POST', 
        Uri.parse('$_baseUrl/ocr/analyze') 
      );
      
      // Handle both web and mobile
      if (kIsWeb) {
        final bytes = await imageFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'upload.png'));
      } else {
        request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));
      }
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (mounted) Navigator.of(context, rootNavigator: true).pop();

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        
        final List<NutrientInfo> parsedNutrients = (data['nutrients'] as List? ?? [])
            .map((n) => NutrientInfo(
                  name: n['name']?.toString() ?? 'Unknown',
                  value: double.tryParse(n['value']?.toString() ?? '0.0') ?? 0.0,
                  unit: n['unit']?.toString() ?? 'g',
                  dailyPercentage: n['dailyPercentage'] != null 
                      ? double.tryParse(n['dailyPercentage'].toString()) 
                      : null,
                ))
            .toList();

        final extractedProduct = Product(
          id: "ocr_${DateTime.now().millisecondsSinceEpoch}",
          barcode: data['barcode']?.toString() ?? "0000000000000", 
          name: data['product_name']?.toString() ?? "Label Detected",
          brand: data['brand']?.toString() ?? "Scanned Product",
          imageUrl: data['image_url']?.toString(), 
          servingSize: data['serving_size']?.toString() ?? "100g",
          allergens: List<String>.from(data['allergens'] ?? []), 
          ingredients: List<String>.from(data['ingredients'] ?? []),
          nutrients: parsedNutrients, 
          category: data['category']?.toString() ?? "General Food",
        );

        _processAndOpen(extractedProduct);
      } else {
        throw Exception("Server returned ${response.statusCode}");
      }
    } catch (e) {
      if (mounted) {
        try { Navigator.of(context, rootNavigator: true).pop(); } catch (_) {}
      }
      _showError("OCR analysis failed. Make sure the backend is running.");
    }
  }

  // ─── 4. PROCESS RESULT & NAVIGATE ───────────────────────
  void _processAndOpen(Product p) async {
    _showLoadingDialog("Preparing AI Analysis...");
    
    try {
      final profileProvider = Provider.of<HealthProfileProvider>(context, listen: false);
      final profile = profileProvider.profile;
      
      final risk = RiskEngine.assess(p, profile);
      
      final scanResult = ScanResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        product: p,
        riskAssessment: risk,
        scannedAt: DateTime.now(),
        healthProfileId: profile.id,
      );

      if (mounted) {
        Provider.of<ScanHistoryProvider>(context, listen: false).addScan(scanResult, profile);
      }
      
      // Fetch alternatives safely (Non-blocking)
      List<Product> alternatives = [];
      try {
        alternatives = await OpenFoodFactsService.alternativesByCategory(p.category ?? "General Food", fallbackName: p.name).timeout(const Duration(seconds: 12));
      } catch (e) {
        debugPrint("Alternative fetch timed out or failed: $e");
      }
      
      if (!mounted) return;
      // Close loading dialog
      Navigator.of(context, rootNavigator: true).pop();

      Navigator.push(context, MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(
          product: p, 
          risk: risk, 
          alternatives: alternatives,
        ),
      ));
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      _showError("Could not open product details: $e");
    }
  }

  // ─── BUILD UI ──────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final profile = context.watch<HealthProfileProvider>().profile;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Scan & Analyze", style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFF14B8A6),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (showCamera)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _camera?.dispose();
                setState(() {
                  showCamera = false;
                  _camera = null;
                });
              },
            ),
        ],
      ),
      body: showCamera ? _cameraView() : _mainContent(profile),
    );
  }

  Widget _mainContent(HealthProfile profile) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Profile Banner ──
          _buildProfileBanner(profile),
          const SizedBox(height: 16),

          // ── Search Section ──
          Text("Search Product", style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _buildSearchField(
            controller: _searchController,
            hint: "Type product name (Nutella, Oreo)...",
            icon: Icons.search,
            onChanged: onSearch,
          ),

          const SizedBox(height: 12),

          // ── Barcode Input ──
          Text("Manual Barcode", style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildSearchField(
                  controller: _barcodeController,
                  hint: "Enter barcode...",
                  icon: Icons.qr_code,
                  onChanged: (_) {},
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_forward, color: Colors.white),
                  onPressed: () => _searchByBarcode(_barcodeController.text.trim()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Loading / Results ──
          if (searching)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(color: Color(0xFF14B8A6)),
            ),

          if (searchResults.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              "${searchResults.length} results found",
              style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            ...searchResults.map((p) => _buildProductTile(p, profile)),
          ] else if (!searching && _searchController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Icon(Icons.search_off, size: 48, color: Colors.grey.shade300),
                  const SizedBox(height: 8),
                  Text(
                    "No products found for \"${_searchController.text}\"",
                    style: GoogleFonts.outfit(color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // ── Action Buttons ──
          Text("Capture & Analyze", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            "Take a photo of a nutrition label or upload from gallery.",
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _actionButton(
                  icon: Icons.camera_enhance,
                  label: "Live Camera",
                  color: const Color(0xFF14B8A6),
                  onTap: _openCamera,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  icon: Icons.photo_library, // Changed from edit to photo_library for clarity
                  label: "Upload Label",
                  color: const Color(0xFF6366F1),
                  onTap: _pickGallery,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _actionButton(
            icon: Icons.edit_note,
            label: "Manual Nutrient Entry",
            color: const Color(0xFFF59E0B),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManualInputScreen())),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ─── UI COMPONENTS ─────────────────────────────────────

  Widget _buildProfileBanner(HealthProfile profile) {
    final conditions = <String>[];
    if (profile.hasDiabetes) conditions.add("Diabetic");
    if (profile.hasHypertension) conditions.add("Hypertension");
    if (profile.hasHeartDisease) conditions.add("Heart Disease");
    final condText = conditions.isEmpty ? "General" : conditions.join(" • ");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.shield, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "PERSONALIZED ANALYSIS ACTIVE",
                  style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white60, letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                Text(
                  condText,
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required Function(String) onChanged,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      style: GoogleFonts.outfit(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF14B8A6), size: 22),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF14B8A6), width: 2),
        ),
      ),
    );
  }

  // Detect data source: USDA FDC IDs are purely numeric & 6-8 digits
  static bool _isUsda(Product p) {
    final code = p.barcode.trim();
    return RegExp(r'^\d{6,8}$').hasMatch(code);
  }

  Widget _sourceBadge(Product p) {
    final usda = _isUsda(p);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: usda
              ? [const Color(0xFF1D4ED8), const Color(0xFF3B82F6)]   // USDA — blue
              : [const Color(0xFF059669), const Color(0xFF10B981)],  // OFF — green
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(usda ? Icons.science : Icons.public, color: Colors.white, size: 10),
          const SizedBox(width: 3),
          Text(
            usda ? "USDA" : "Open Food Facts",
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.3),
          ),
        ],
      ),
    );
  }

  Widget _buildProductTile(Product p, HealthProfile profile) {
    RiskAssessment risk;
    try {
      risk = RiskEngine.assess(p, profile);
    } catch (e) {
      risk = RiskAssessment(level: RiskLevel.low, score: 0, shapContributions: [], summary: "Error assessing risk", warnings: [], recommendations: []);
    }

    final riskColor = risk.level == RiskLevel.high
        ? const Color(0xFFEF4444)
        : risk.level == RiskLevel.medium
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981);

    final riskEmoji = risk.level == RiskLevel.high ? "🔴" : risk.level == RiskLevel.medium ? "🟡" : "🟢";

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.06),
      margin: const EdgeInsets.only(top: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _processAndOpen(p),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // ── Product Image ──
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 56,
                  height: 56,
                  color: Colors.grey.shade100,
                  child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                      ? Image.network(p.imageUrl!, fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => const Icon(Icons.fastfood, color: Colors.grey, size: 28))
                      : const Icon(Icons.fastfood, color: Colors.grey, size: 28),
                ),
              ),
              const SizedBox(width: 12),

              // ── Name + Source Badge ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(p.brand,
                        style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    _sourceBadge(p),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // ── Risk Badge ──
              Column(
                children: [
                  Text(riskEmoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: riskColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      risk.level.name.toUpperCase(),
                      style: GoogleFonts.outfit(color: riskColor, fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13, color: color)),
          ],
        ),
      ),
    );
  }

  // ─── CAMERA VIEW ────────────────────────────────────────
  Widget _cameraView() {
    if (cameraInitializing) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF14B8A6)),
            SizedBox(height: 16),
            Text("Initializing camera..."),
          ],
        ),
      );
    }

    if (_camera == null || !_camera!.value.isInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            Text("Camera not available", style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => setState(() => showCamera = false),
              child: const Text("Go Back"),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Full-screen camera preview (Flipped for Web/Front Cameras)
        Positioned.fill(
          child: kIsWeb 
              ? Transform.scale(scaleX: -1, child: CameraPreview(_camera!)) 
              : CameraPreview(_camera!),
        ),

        // Overlay guide
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.transparent),
            ),
            child: Center(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                height: MediaQuery.of(context).size.height * 0.45,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF14B8A6), width: 3.0),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),

        // Top instruction
        Positioned(
          top: 20,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "📷 Align the nutrition label inside the frame",
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ),

        // Bottom controls
        Positioned(
          bottom: 30,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Gallery button
              FloatingActionButton(
                heroTag: "gallery",
                onPressed: () {
                  setState(() => showCamera = false);
                  _camera?.dispose();
                  _pickGallery();
                },
                backgroundColor: Colors.white,
                child: const Icon(Icons.photo_library, color: Color(0xFF14B8A6)),
              ),

              // Capture button
              FloatingActionButton.large(
                heroTag: "capture",
                onPressed: () async {
                  try {
                    final img = await _camera!.takePicture();
                    setState(() => showCamera = false);
                    _camera?.dispose();
                    _uploadAndAnalyze(XFile(img.path));
                  } catch (e) {
                    _showError("Failed to capture image.");
                  }
                },
                backgroundColor: const Color(0xFF14B8A6),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 36),
              ),

              // Close button
              FloatingActionButton(
                heroTag: "close",
                onPressed: () {
                  _camera?.dispose();
                  setState(() {
                    showCamera = false;
                    _camera = null;
                  });
                },
                backgroundColor: Colors.white,
                child: const Icon(Icons.close, color: Colors.red),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── CAMERA INIT ────────────────────────────────────────
  Future<void> _openCamera() async {
    setState(() => cameraInitializing = true);
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        _showError("No camera available on this device.");
        setState(() => cameraInitializing = false);
        return;
      }
      _camera = CameraController(cams.first, ResolutionPreset.high, enableAudio: false);
      await _camera!.initialize();
      if (mounted) {
        setState(() {
          showCamera = true;
          cameraInitializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => cameraInitializing = false);
        _showError("Camera init failed: $e");
      }
    }
  }

  // ─── GALLERY PICK ───────────────────────────────────────
  Future<void> _pickGallery() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (img != null) _uploadAndAnalyze(img);
  }

  // ─── DIALOGS ────────────────────────────────────────────
  void _showLoadingDialog(String msg) {
    showDialog(
      context: context, 
      barrierDismissible: false, 
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const CircularProgressIndicator(color: Color(0xFF14B8A6)),
            const SizedBox(width: 20),
            Expanded(child: Text(msg, style: GoogleFonts.outfit(fontSize: 14))),
          ],
        ),
      ),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: GoogleFonts.outfit())),
          ],
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}