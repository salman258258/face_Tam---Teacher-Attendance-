import 'dart:io';
import 'dart:ui';
import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class FaceRecognitionService {
  Interpreter? _interpreter;

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: false,
      enableClassification: false,
    ),
  );

  static const int INPUT_SIZE = 112;
  static const int OUTPUT_SIZE = 192;

  Future<void> loadModel() async {
    try {
      _interpreter =
          await Interpreter.fromAsset('assets/models/mobilefacenet.tflite');
      print('Model TFLite berhasil dimuat.');
    } catch (e) {
      print('Gagal memuat model: $e');
      rethrow;
    }
  }

  Future<List<double>?> predict(InputImage inputImage) async {
    if (_interpreter == null) {
      print('Error: Model belum dimuat!');
      return null;
    }

    final List<Face> faces = await _faceDetector.processImage(inputImage);
    if (faces.isEmpty || inputImage.filePath == null) {
      return null;
    }

    final Face face = faces.first;

    final imageBytes = await File(inputImage.filePath!).readAsBytes();
    img.Image? originalImage = img.decodeImage(imageBytes);

    if (originalImage == null) return null;

    final Rect boundingBox = face.boundingBox;

    final int x = boundingBox.left.toInt().clamp(0, originalImage.width - 1);
    final int y = boundingBox.top.toInt().clamp(0, originalImage.height - 1);
    final int width =
        boundingBox.width.toInt().clamp(1, originalImage.width - x);
    final int height =
        boundingBox.height.toInt().clamp(1, originalImage.height - y);

    final img.Image croppedFace = img.copyCrop(
      originalImage,
      x: x,
      y: y,
      width: width,
      height: height,
    );

    final img.Image resizedFace = img.copyResize(
      croppedFace,
      width: INPUT_SIZE,
      height: INPUT_SIZE,
    );

    final input = List.generate(
      1,
      (_) => List.generate(
        INPUT_SIZE,
        (_) => List.generate(
          INPUT_SIZE,
          (_) => List.filled(3, 0.0),
        ),
      ),
    );

    for (var i = 0; i < INPUT_SIZE; i++) {
      for (var j = 0; j < INPUT_SIZE; j++) {
        final pixel = resizedFace.getPixel(j, i);

        final r = pixel.r.toDouble();
        final g = pixel.g.toDouble();
        final b = pixel.b.toDouble();

        input[0][i][j][0] = (r - 127.5) / 128.0;
        input[0][i][j][1] = (g - 127.5) / 128.0;
        input[0][i][j][2] = (b - 127.5) / 128.0;
      }
    }

    final output = List.filled(1, List.filled(OUTPUT_SIZE, 0.0));

    _interpreter!.run(input, output);
    final embedding = output.first.cast<double>();

    /// 🔥 NORMALISASI EMBEDDING
    return _normalizeEmbedding(embedding);
  }

  Future<List<double>> getFaceEmbedding(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);

    final embedding = await predict(inputImage);

    if (embedding == null) {
      throw Exception('Gagal menghasilkan embedding wajah');
    }

    return embedding;
  }

  // ================================
  // NORMALIZE VECTOR
  // ================================

  List<double> _normalizeEmbedding(List<double> embedding) {
    double norm = 0;
    for (var e in embedding) {
      norm += e * e;
    }
    norm = sqrt(norm);
    return embedding.map((e) => e / norm).toList();
  }

  // ================================
  // COSINE SIMILARITY
  // ================================

  double calculateSimilarity(
    List<double> emb1,
    List<double> emb2,
  ) {
    double dotProduct = 0;
    double normA = 0;
    double normB = 0;
    for (int i = 0; i < emb1.length; i++) {
      dotProduct += emb1[i] * emb2[i];
      normA += emb1[i] * emb1[i];
      normB += emb2[i] * emb2[i];
    }
    normA = sqrt(normA);
    normB = sqrt(normB);
    return dotProduct / (normA * normB);
  }

  // ================================
  // MATCH CHECK
  // ================================

  bool isMatch(
    List<double> newEmbedding,
    List<double> storedEmbedding,
    {double threshold = 0.70}
  ) {
    final similarity = calculateSimilarity(
      newEmbedding,
      storedEmbedding,
    );
    // ignore: avoid_print
    print("Similarity Score: $similarity");
    return similarity > threshold;
  }
}

