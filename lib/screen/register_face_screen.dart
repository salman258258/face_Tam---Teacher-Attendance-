import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:face_tam/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import '../services/face_recognition_service.dart';
import '../services/firebase_service.dart';
import '../utils/math_utils.dart';

class RegisterFaceScreen extends StatefulWidget {
  const RegisterFaceScreen({super.key});

  @override
  State<RegisterFaceScreen> createState() => _RegisterFaceScreenState();
}

class _RegisterFaceScreenState extends State<RegisterFaceScreen> {
  late CameraController _cameraController;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  bool _isSaving = false;

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  final FaceRecognitionService _faceService = FaceRecognitionService();
  final FirebaseService _firebaseService = FirebaseService();

  final List<List<double>> _capturedEmbeddings = [];

  void _showFaceErrorDialog(String message) {
  showDialog(
    context: context,
    barrierDismissible: false, // ❌ biar ga bisa ditutup sembarangan
    builder: (context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 8),
            Text("Gagal"),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);

              /// 🔥 reset capture
              setState(() {
                _capturedEmbeddings.clear();
                _isSaving = false;
              });
            },
            child: const Text("Coba Lagi"),
          ),
        ],
      );
    },
  );
}

  @override
  void initState() {
    super.initState();
    _initCamera();
    _faceService.loadModel();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();

    _cameraController = CameraController(
      cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front),
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController.initialize();

    setState(() => _isCameraInitialized = true);
  }

  Future<File> _fixMirror(File file) async {
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) return file;

    final flipped = img.flipHorizontal(image);

    final fixedFile = File(file.path)
      ..writeAsBytesSync(img.encodeJpg(flipped));

    return fixedFile;
  }

  Future<void> _captureFace() async {
    if (_isProcessing || _isSaving) return;

    setState(() => _isProcessing = true);

    try {
      final XFile picture = await _cameraController.takePicture();
      File file = File(picture.path);

      /// 🔥 FIX MIRROR
      file = await _fixMirror(file);

      final inputImage = InputImage.fromFile(file);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        _showFaceErrorDialog('Wajah tidak terdeteksi, silakan coba lagi');
        return;
      }

      final embedding = await _faceService.getFaceEmbedding(file);
      _capturedEmbeddings.add(embedding);

      if (kDebugMode) {
        print('Embedding ke-${_capturedEmbeddings.length}');
      }

      if (_capturedEmbeddings.length >= 3) {
        _isSaving = true;
        await _saveFaceData(file);
      }
    } catch (e) {
      _showSnack('Gagal capture wajah');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveFaceData(File file) async {
    try {
      final averagedEmbedding =
          MathUtils.averageEmbeddings(_capturedEmbeddings);

      final uid = FirebaseAuth.instance.currentUser!.uid;

      final imageBase64 =
          base64Encode(await file.readAsBytes());

      await _firebaseService.saveFaceEmbedding(
        uid: uid,
        embeddings: averagedEmbedding,
        model: 'mobilefacenet',
        imageBase64: imageBase64,
      );

      _showSnack('Wajah berhasil didaftarkan');

      _capturedEmbeddings.clear();

      Get.offAllNamed(AppRoutes.VERIFIED);
    } catch (e) {
      _showSnack('Gagal menyimpan wajah');
      _capturedEmbeddings.clear();
    } finally {
      _isSaving = false;
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: !_isCameraInitialized
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [

                /// 🔥 FIX LAYOUT (NO ERROR)
                Positioned.fill(
                  child: AspectRatio(
                    aspectRatio:
                        _cameraController.value.aspectRatio,
                    child: CameraPreview(_cameraController),
                  ),
                ),

                /// 🔥 OVERLAY
                SafeArea(
                  child: Column(
                    children: [

                      const SizedBox(height: 200),

                      /// 🔥 FRAME WAJAH (LEBIH TURUN & BAGUS)
                      Center(
                        child: Container(
                          width: 260,
                          height: 340,
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: Colors.white, width: 3),
                            borderRadius:
                                BorderRadius.circular(140),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        "Posisikan wajah di dalam frame",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),

                      /// 🔥 BUTTON
                      Column(
                        children: [
                          GestureDetector(
                            onTap: _captureFace,
                            child: Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white,
                                    width: 4),
                              ),
                              child: _isProcessing
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child:
                                          CircularProgressIndicator(
                                              color: Colors.white),
                                    )
                                  : const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            'Ambil ${_capturedEmbeddings.length}/3',
                            style: const TextStyle(
                                color: Colors.white),
                          ),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}


