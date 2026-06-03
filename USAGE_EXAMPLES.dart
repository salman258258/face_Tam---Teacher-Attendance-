// Example: How to use the Face Recognition System
// Copy this to understand integration points

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:camera/camera.dart';

import 'services/firebase_service.dart';
import 'services/face_recognition_service.dart';
import 'utils/math_utils.dart';
import 'screen/register_face_screen.dart';

// ============================================================================
// EXAMPLE 1: Open Face Registration Screen
// ============================================================================
class ExampleOpenRegistration {
  void openFaceRegistration(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegisterFaceScreen(
          uid: user.uid,
          nip: '2401234567', // Get from user data
          nama: user.displayName ?? 'User',
        ),
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 2: Create New User with Face Registration
// ============================================================================
class ExampleCreateUser {
  final firebaseService = FirebaseService();

  Future<void> createNewUser({
    required String uid,
    required String nip,
    required String nama,
    required String role,
    required String schoolLocation,
  }) async {
    try {
      await firebaseService.createOrUpdateUser(
        uid: uid,
        nip: nip,
        nama: nama,
        role: role,
        schoolLocation: schoolLocation,
        isFaceRegistered: false, // Will be true after registration
      );
      print('User created successfully');
    } catch (e) {
      print('Error creating user: $e');
    }
  }
}

// ============================================================================
// EXAMPLE 3: Verify Face During Attendance
// ============================================================================
class ExampleAttendanceVerification {
  final firebaseService = FirebaseService();
  final faceRecognitionService = FaceRecognitionService();

  Future<bool> verifyAndMarkAttendance({
    required String uid,
    required CameraImage cameraImage,
  }) async {
    try {
      // 1. Detect face in camera image
      final inputImage = _getCameraImage(cameraImage);
      final faces = await faceRecognitionService.detectFaces(inputImage);

      if (faces.isEmpty) {
        print('No face detected');
        return false;
      }

      final face = faces.first;

      // 2. Check face quality
      if (!faceRecognitionService.isFaceQualityGood(face)) {
        print('Face quality not good');
        return false;
      }

      // 3. Convert camera image to regular image
      final imageBytes = await cameraImage.planes[0].bytes;
      final decodedImage = img.decodeImage(imageBytes);
      if (decodedImage == null) return false;

      // 4. Crop face region
      final croppedFace =
          faceRecognitionService.cropFaceFromImage(decodedImage, face);

      // 5. Check anti-spoofing
      final spoofingScore =
          await faceRecognitionService.isFaceReal(croppedFace);
      if (spoofingScore < 0.5) {
        print('Face spoofing detected');
        return false;
      }

      // 6. Extract embedding
      final currentEmbedding =
          await faceRecognitionService.extractFaceEmbedding(croppedFace);

      // 7. Get stored embeddings
      final storedData = await firebaseService.getFaceEmbeddings(uid);
      if (storedData == null) {
        print('No face embeddings found for user');
        return false;
      }

      // 8. Find average embedding (last one with isAverage: true)
      final embeddingsList = storedData['embeddings'] as List;
      List<double>? averageEmbedding;

      for (var emb in embeddingsList) {
        if (emb['isAverage'] == true) {
          averageEmbedding = List<double>.from(emb['embedding'] as List);
          break;
        }
      }

      if (averageEmbedding == null) {
        print('Average embedding not found');
        return false;
      }

      // 9. Compare embeddings using cosine similarity
      final similarity =
          MathUtils.cosineSimilarity(currentEmbedding, averageEmbedding);

      // 10. Check if match (threshold: 0.5)
      const threshold = 0.5;
      if (similarity < threshold) {
        print('Face does not match. Similarity: $similarity');
        return false;
      }

      // 11. Get user data
      final userData = await firebaseService.getUserData(uid);
      if (userData == null) return false;

      // 12. Get current location
      final position = await Geolocator.getCurrentPosition();
      final location = GeoPoint(position.latitude, position.longitude);

      // 13. Mark attendance
      await firebaseService.saveAttendance(
        uid: uid,
        nip: userData['nip'],
        nama: userData['nama'],
        tanggal: DateTime.now(),
        status: 'Hadir',
        lokasi: location,
        similarityScore: similarity,
      );

      print('Attendance marked successfully. Similarity: $similarity');
      return true;
    } catch (e) {
      print('Error verifying face: $e');
      return false;
    }
  }

  InputImage _getCameraImage(CameraImage image) {
    final WriteBuffer allBytes = WriteBuffer();
    for (Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().asUint8List();

    final Size imageSize =
        Size(image.width.toDouble(), image.height.toDouble());

    final inputImageFormat = InputImageFormatValue.fromRawValue(image.format.raw) ??
        InputImageFormat.nv21;

    final planeData = image.planes.map(
      (Plane plane) {
        return InputImagePlaneMetadata(
          offset: 0,
          size: Size(plane.bytesPerRow.toDouble(), plane.bytesPerLine.toDouble()),
          bytesPerRow: plane.bytesPerRow,
        );
      },
    ).toList();

    final inputImageData = InputImageData(
      size: imageSize,
      imageRotation: InputImageRotation.rotation0deg,
      inputImageFormat: inputImageFormat,
      planeData: planeData,
    );

    return InputImage.fromBytes(bytes: bytes, inputImageData: inputImageData);
  }
}

// ============================================================================
// EXAMPLE 4: Query Attendance Records
// ============================================================================
class ExampleQueryAttendance {
  final firebaseService = FirebaseService();

  Future<void> getAttendanceThisMonth(String uid) async {
    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, 1);
      final endDate =
          DateTime(now.year, now.month + 1, 0); // Last day of month

      final records = await firebaseService.getAttendanceRecords(
        uid,
        startDate: startDate,
        endDate: endDate,
      );

      for (var record in records) {
        print('${record['tanggal']}: ${record['status']} - '
            'Similarity: ${record['similarityScore']}');
      }
    } catch (e) {
      print('Error getting attendance records: $e');
    }
  }

  Future<void> getAttendanceByDate(DateTime date) async {
    try {
      final records = await firebaseService.getAttendanceByDate(date);

      for (var record in records) {
        print('${record['nama']}: ${record['status']} - '
            'Similarity: ${record['similarityScore']}');
      }
    } catch (e) {
      print('Error getting attendance by date: $e');
    }
  }
}

// ============================================================================
// EXAMPLE 5: Check Face Registration Status
// ============================================================================
class ExampleCheckRegistration {
  final firebaseService = FirebaseService();

  Future<void> checkFaceRegistrationStatus(String uid) async {
    try {
      final isRegistered = await firebaseService.hasFaceRegistered(uid);

      if (isRegistered) {
        print('User has registered face');
        
        // Get embedding details
        final data = await firebaseService.getFaceEmbeddings(uid);
        print('Embeddings registered at: ${data?['registered_at']}');
        print('Total photos: ${(data?['embeddings'] as List).length}');
      } else {
        print('User has not registered face');
      }
    } catch (e) {
      print('Error checking registration: $e');
    }
  }
}

// ============================================================================
// EXAMPLE 6: Compare Two Embeddings
// ============================================================================
class ExampleEmbeddingComparison {
  void compareEmbeddings() {
    // Example embeddings (192D vectors)
    final embedding1 = List<double>.generate(192, (_) => 0.5);
    final embedding2 = List<double>.generate(192, (_) => 0.51);

    // Calculate cosine similarity
    final similarity = MathUtils.cosineSimilarity(embedding1, embedding2);
    print('Similarity: $similarity');
    print('Similarity %: ${MathUtils.similarityToPercentage(similarity)}%');

    // Check if match
    final isMatch = MathUtils.isMatching(
      embedding1,
      embedding2,
      threshold: 0.5,
    );
    print('Is match: $isMatch');

    // Calculate Euclidean distance
    final distance = MathUtils.euclideanDistance(embedding1, embedding2);
    print('Euclidean distance: $distance');
  }
}

// ============================================================================
// EXAMPLE 7: Batch Operations
// ============================================================================
class ExampleBatchOperations {
  final firebaseService = FirebaseService();

  Future<void> getAllUsersWithRegisteredFaces() async {
    try {
      final users = await firebaseService.getUsersWithRegisteredFaces();

      for (var user in users) {
        print('${user['nama']} (${user['nip']}): Face registered');
      }
    } catch (e) {
      print('Error getting users: $e');
    }
  }

  Future<void> getAllUsers() async {
    try {
      final users = await firebaseService.getAllUsers();

      for (var user in users) {
        final status = user['isFaceRegistered'] ? '✓' : '✗';
        print('$status ${user['nama']} - Role: ${user['role']}');
      }
    } catch (e) {
      print('Error getting users: $e');
    }
  }
}

// ============================================================================
// EXAMPLE 8: Re-register Face (Delete and Re-create)
// ============================================================================
class ExampleReregisterFace {
  final firebaseService = FirebaseService();

  Future<void> reregisterFace(String uid, BuildContext context) async {
    try {
      // Delete old embeddings
      await firebaseService.deleteFaceEmbeddings(uid);
      print('Old face embeddings deleted');

      // Navigate to registration screen
      // User can now register new face
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RegisterFaceScreen(
            uid: uid,
            nip: '2401234567',
            nama: 'User',
          ),
        ),
      );
    } catch (e) {
      print('Error reregistering face: $e');
    }
  }
}

// ============================================================================
// EXAMPLE 9: Real-time Attendance Dashboard
// ============================================================================
class ExampleAttendanceDashboard extends StatefulWidget {
  final String uid;

  const ExampleAttendanceDashboard({Key? key, required this.uid})
      : super(key: key);

  @override
  State<ExampleAttendanceDashboard> createState() =>
      _ExampleAttendanceDashboardState();
}

class _ExampleAttendanceDashboardState
    extends State<ExampleAttendanceDashboard> {
  final firebaseService = FirebaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Presensi')),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('presensi')
            .where('uid', isEqualTo: widget.uid)
            .orderBy('tanggal', descending: true)
            .limit(30)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final similarity = data['similarityScore'] as double;

              return ListTile(
                title: Text('${data['tanggal']}'),
                subtitle: Text('Status: ${data['status']}'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: similarity > 0.7 ? Colors.green : Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${(similarity * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
