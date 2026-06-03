import 'dart:io';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:face_tam/routes/app_routes.dart';
import 'package:face_tam/screen/home_screen.dart';
import 'package:face_tam/screen/presensi_result_screen.dart';
import 'package:face_tam/services/firebase_service.dart';
import 'package:face_tam/services/face_recognition_service.dart';
import 'package:face_tam/services/presensi_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';


class PresensiCameraScreen extends StatefulWidget {
  final PresensiType type;

  const PresensiCameraScreen({super.key, required this.type});

  @override
  State<PresensiCameraScreen> createState() =>
      _PresensiCameraScreenState();
}

class _PresensiCameraScreenState
    extends State<PresensiCameraScreen> {
  late CameraController _cameraController;
  bool _cameraReady = false;
  bool _loading = false;

  final _faceService = FaceRecognitionService();
  final _firebaseService = FirebaseService();
  final _presensiService = PresensiService();

  final _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  @override
  void initState() {
    super.initState();
    _initCamera();
    _faceService.loadModel();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();

    final frontCam = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
    );

    _cameraController = CameraController(
      frontCam,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController.initialize();

    if (!mounted) return;
    setState(() => _cameraReady = true);
  }

  Future<void> _doPresensi() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;

      final typeString =
          widget.type == PresensiType.masuk ? 'MASUK' : 'PULANG';

      final presensiToday =
          await _firebaseService.getPresensiHariIni(user.uid);

bool sudahMasuk = presensiToday.docs.any(
  (d) => d.data().toString().contains('masuk'),
);

bool sudahPulang = presensiToday.docs.any(
  (d) => d.data().toString().contains('pulang'),
);

      /// ================= VALIDASI AWAL =================
    if (widget.type == PresensiType.masuk && sudahMasuk) {
  _goResult(false, "Kamu sudah presensi masuk");
  return;
}

if (widget.type == PresensiType.pulang && !sudahMasuk) {
  _goResult(false, "Pastikan presensi masuk terlebih dahulu");
  return;
}

if (widget.type == PresensiType.pulang && sudahPulang) {
  _goResult(false, "Kamu sudah presensi pulang");
  return;
}

final now = DateTime.now().hour;

if (widget.type == PresensiType.masuk && now > 24) {
  _goResult(false, "Batas presensi masuk lewat");
  return;
}

if (widget.type == PresensiType.pulang && now < 15) {
  _goResult(false, "Belum waktunya pulang");
  return;
}

      /// ================= LOKASI =================
      final position = await Geolocator.getCurrentPosition();

      final distance = _presensiService.calculateDistance(
        userLat: position.latitude,
        userLng: position.longitude,
      );

      if (!_presensiService.isWithinSchoolRadius(distance)) {
        _goResult(false, "Lokasi di luar area sekolah");
        return;
      }

      /// ================= FOTO =================
      final picture = await _cameraController.takePicture();
      final file = File(picture.path);

      final inputImage = InputImage.fromFile(file);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        _goResult(false, "Wajah tidak terdeteksi");
        return;
      }

      /// ================= FACE MATCH =================
      final captured =
          await _faceService.getFaceEmbedding(file);

      final faceData =
          await _firebaseService.getFaceEmbedding(user.uid);

      final stored = (faceData?['embeddings'] as List)
          .map((e) => (e as num).toDouble())
          .toList();

      final similarity =
          _faceService.calculateSimilarity(captured, stored);

      final error =
          await _firebaseService.validatePresensi(
        uid: user.uid,
        distance: distance,
        similarity: similarity,
        type: typeString,
      );

      if (error != null) {
        _goResult(false, error);
        return;
      }

      /// ================= SIMPAN =================
      final userData =
          await _firebaseService.getUser(user.uid);

      await _firebaseService.savePresensi(
        uid: user.uid,
        nip: userData?['nip'] ?? '-',
        nama: userData?['nama'] ?? '-',
        schoolId: userData?['school_id'] ?? '',
        lokasi: GeoPoint(position.latitude, position.longitude),
        distance: distance,
        similarityScore: similarity,
        type: typeString,
      );

      _goResult(true, "Berhasil Presensi $typeString");
    } catch (e) {
  print("ERROR: $e");
  _goResult(false, "Terjadi error: $e");
} finally {
      setState(() => _loading = false);
    }
  }

  void _goResult(bool success, String message) {
    Get.off(() => PresensiResultScreen(
          success: success,
          message: message,
          buttonText:
              success ? "Lihat History" : "Coba Lagi",
          onPressed: () {
            success
                ? Get.offAllNamed(AppRoutes.HISTORY)
                : Get.back();
          },
        ));
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_cameraReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final size = MediaQuery.of(context).size;
    final scale = _cameraController.value.aspectRatio / size.aspectRatio;

  return Scaffold(
  backgroundColor: Colors.black,
  body: Stack(
    children: [

      /// ✅ FIX FINAL: FULLSCREEN, NO ZOOM ANEH, NO MIRING
      Positioned.fill(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _cameraController.value.previewSize!.height,
            height: _cameraController.value.previewSize!.width,
            child: CameraPreview(_cameraController),
          ),
        ),
      ),

      /// OVERLAY
      Container(
        color: Colors.black.withOpacity(0.3),
      ),

      /// FRAME WAJAH
      Center(
        child: Container(
          width: 250,
          height: 320,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 3),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),

      /// BUTTON
      Positioned(
        bottom: 40,
        left: 0,
        right: 0,
        child: Center(
          child: GestureDetector(
            onTap: _doPresensi,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Icon(Icons.camera_alt,
                      color: Colors.white, size: 30),
            ),
          ),
        ),
      )
    ],
  ),
);
  }
}