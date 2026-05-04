import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models.dart'; // Ensure your models are here
import 'product_details.dart';

class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  int _selectedCameraIndex = 0;
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _setupCameras();
  }

  Future<void> _setupCameras() async {
    _cameras = await availableCameras();
    
    // AUTO-DETECT IRIUN: Try to find "Iriun" in the camera names
    for (int i = 0; i < _cameras!.length; i++) {
      if (_cameras![i].name.toLowerCase().contains('iriun')) {
        _selectedCameraIndex = i;
        break;
      }
    }

    if (_cameras!.isNotEmpty) {
      _initCamera(_cameras![_selectedCameraIndex]);
    }
  }

  Future<void> _initCamera(CameraDescription camera) async {
    _controller = CameraController(camera, ResolutionPreset.high);
    await _controller!.initialize();
    if (mounted) setState(() {});
  }

  // ALLOWS YOU TO TOGGLE CAMERAS IF IRIUN ISN'T DEFAULT
  void _switchCamera() {
    if (_cameras == null || _cameras!.isEmpty) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras!.length;
    _initCamera(_cameras![_selectedCameraIndex]);
  }

  Future<void> _captureAndAnalyze() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    
    setState(() => _isAnalyzing = true);
    
    try {
      final XFile image = await _controller!.takePicture();
      final bytes = await image.readAsBytes();

      var request = http.MultipartRequest('POST', Uri.parse('http://127.0.0.1:8000/ocr-predict'));
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'label.jpg'));

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var data = json.decode(responseData);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProductDetailsScreen(
            product: Product.fromJson(data['product']),
            risk: RiskAssessment.fromJson(data['risk']),
            alternatives: data['alternatives'],
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Scan Product Label"),
        actions: [
          IconButton(
            icon: Icon(Icons.switch_video),
            onPressed: _switchCamera, // Click this to switch to Iriun if it's not showing
            tooltip: "Switch Camera",
          )
        ],
      ),
      body: Stack(
        children: [
          CameraPreview(_controller!),
          if (_isAnalyzing) Center(child: CircularProgressIndicator(color: Colors.white)),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: FloatingActionButton.extended(
                onPressed: _isAnalyzing ? null : _captureAndAnalyze,
                label: Text(_isAnalyzing ? "ANALYZING..." : "ANALYZE LABEL"),
                icon: Icon(Icons.camera_alt),
                backgroundColor: Colors.green,
              ),
            ),
          )
        ],
      ),
    );
  }
}