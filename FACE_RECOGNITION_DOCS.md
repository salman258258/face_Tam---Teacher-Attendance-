# Face Recognition & Attendance System Documentation

## Overview
This is a complete implementation of a face recognition system for attendance management (TAM - Time Attendance Management) built with Flutter and Firebase.

## 📁 Project Structure

```
lib/
├── services/
│   ├── firebase_service.dart      # Firebase Firestore operations
│   └── face_recognition_service.dart  # Face detection and embedding extraction
├── utils/
│   └── math_utils.dart            # Vector math and similarity calculations
├── screen/
│   └── register_face_screen.dart   # Face registration UI
```

## 🗄️ Firestore Collections Schema

### 1. `users` Collection
Stores user profile information with face registration status.

```
users/
  └── {uid} (Document ID = Firebase User UID)
      ├── uid: "user123xyz"
      ├── nip: "123456789"
      ├── nama: "Budi Santoso"
      ├── role: "guru" | "admin" | "staff"
      ├── schoolLocation: "Sekolah XYZ"
      ├── isFaceRegistered: true/false
      ├── created_at: Timestamp
      └── updated_at: Timestamp
```

### 2. `face_embeddings` Collection
Stores face embedding vectors for face recognition matching.

```
face_embeddings/
  └── {uid} (Document ID = Firebase User UID from users)
      ├── uid: "user123xyz"
      ├── embeddings: [
      │   {
      │     "index": 1,
      │     "embedding": [0.23, -0.15, 0.87, ..., 192 values total]
      │   },
      │   {
      │     "index": 2,
      │     "embedding": [0.24, -0.16, 0.86, ..., 192 values total]
      │   },
      │   {
      │     "index": 3,
      │     "embedding": [0.22, -0.14, 0.88, ..., 192 values total]
      │   },
      │   {
      │     "index": 0,
      │     "embedding": [0.23, -0.15, 0.87, ..., 192 values total],
      │     "isAverage": true  // Average of all 3 photos
      │   }
      │ ]
      ├── model: "mobilefacenet"
      ├── registered_at: Timestamp
      └── updated_at: Timestamp
```

### 3. `presensi` Collection
Records attendance with face recognition verification.

```
presensi/
  └── {auto_id} (Auto-generated Document ID)
      ├── uid: "user123xyz"
      ├── nip: "123456789"
      ├── nama: "Budi Santoso"
      ├── tanggal: "2026-01-24" (Date in YYYY-MM-DD)
      ├── jam: Timestamp (Time with full timestamp)
      ├── status: "Hadir" | "Terlambat" | "Izin" | "Sakit"
      ├── lokasi: GeoPoint(latitude: -7.123, longitude: 110.456)
      ├── similarityScore: 0.87 (0-1, how confident the match is)
      └── created_at: Timestamp
```

## 🎯 Key Features

### 1. Face Registration (`register_face_screen.dart`)
- **3-Photo Capture**: Users take 3 photos from different angles
- **Live Face Detection**: Real-time feedback on face position and quality
- **Quality Checks**:
  - Face alignment (head pose)
  - Minimum face size
  - Eye opening detection
- **Anti-Spoofing**: Detects if face is real or fake (3D/2D attacks)
- **Embedding Extraction**: Converts face images to 192-dimensional vectors using MobileFaceNet
- **Average Embedding**: Computes average of 3 embeddings for better recognition accuracy

### 2. Face Recognition Service (`face_recognition_service.dart`)
- **Face Detection**: Uses Google ML Kit for face detection
- **Embedding Extraction**: TFLite MobileFaceNet model (192 dimensions)
- **Anti-Spoofing Check**: TFLite Face Anti-Spoofing model
- **Quality Assessment**: Validates face meets recognition requirements
- **Face Cropping**: Extracts face region from full image

### 3. Firebase Service (`firebase_service.dart`)
- **User Management**: CRUD operations for user profiles
- **Embedding Storage**: Save and retrieve face embeddings
- **Attendance Logging**: Record attendance with face match confidence
- **Data Queries**: Get attendance records by date range

### 4. Math Utilities (`math_utils.dart`)
- **Euclidean Distance**: $\sqrt{\sum_{i=1}^{n}(x_i - y_i)^2}$
- **Cosine Similarity**: $\frac{\vec{A} \cdot \vec{B}}{|\vec{A}| \times |\vec{B}|}$ (ranges 0-1)
- **Vector Normalization**: Normalize embeddings to unit length
- **Embedding Averaging**: Average multiple embeddings for stable representation
- **Matching Threshold**: Configurable similarity threshold for recognition

## 🤖 ML Models Used

### 1. MobileFaceNet
- **Purpose**: Extract face embeddings (128D or 192D vectors)
- **Input**: 112×112 RGB image
- **Output**: 192-dimensional face embedding vector
- **Model Size**: Optimized for mobile (small and fast)
- **Location**: `assets/models/mobilefacenet.tflite`

### 2. Face Anti-Spoofing Model
- **Purpose**: Detect fake faces (photos, videos, masks)
- **Input**: 256×256 RGB image
- **Output**: Binary classification (real/fake probability)
- **Confidence Score**: > 0.5 = Real face, < 0.5 = Fake
- **Location**: `assets/models/FaceAntiSpoofing.tflite`

## 📱 Usage Flow

### Registration Flow
```
1. User opens register_face_screen.dart
2. Camera initializes (front-facing)
3. Real-time face detection starts
4. User positions face in guide frame
5. System provides feedback on face quality
6. User captures photo 1 → Embedding extracted
7. User changes angle, captures photo 2 → Embedding extracted
8. User changes angle, captures photo 3 → Embedding extracted
9. Average embedding calculated
10. All embeddings + average saved to Firebase
11. User marked as isFaceRegistered = true
```

### Attendance Flow
```
1. User captures face for attendance
2. Face detected and extracted
3. Embedding created (192D vector)
4. Compare against user's average embedding using cosine similarity
5. Calculate similarityScore (0-1)
6. If similarityScore > threshold (e.g., 0.5):
   → Record attendance with score
   → Status set to "Hadir"
7. If score < threshold:
   → Prompt user to try again
8. Save attendance record with timestamp and location
```

## 🔧 API Reference

### FirebaseService Methods

```dart
// User Management
Future<void> createOrUpdateUser({
  required String uid,
  required String nip,
  required String nama,
  required String role,
  required String schoolLocation,
  required bool isFaceRegistered,
})

Future<Map<String, dynamic>?> getUserData(String uid)

// Face Embeddings
Future<void> saveFaceEmbeddings({
  required String uid,
  required List<Map<String, dynamic>> embeddings,
  required String model,
})

Future<Map<String, dynamic>?> getFaceEmbeddings(String uid)

// Attendance
Future<String> saveAttendance({
  required String uid,
  required String nip,
  required String nama,
  required DateTime tanggal,
  required String status,
  required GeoPoint lokasi,
  required double similarityScore,
})

Future<List<Map<String, dynamic>>> getAttendanceRecords(
  String uid, {
  DateTime? startDate,
  DateTime? endDate,
})

Future<bool> hasFaceRegistered(String uid)
```

### FaceRecognitionService Methods

```dart
// Initialization
Future<void> initialize()

// Face Detection & Processing
Future<List<Face>> detectFaces(InputImage inputImage)
Future<List<double>> extractFaceEmbedding(img.Image croppedFace)
Future<double> isFaceReal(img.Image croppedFace)

// Quality Check
bool isFaceQualityGood(Face face)

// Utilities
img.Image cropFaceFromImage(img.Image fullImage, Face face)
void dispose()
```

### MathUtils Methods

```dart
// Distance & Similarity
static double euclideanDistance(List<double> v1, List<double> v2)
static double cosineSimilarity(List<double> v1, List<double> v2)

// Vector Operations
static List<double> normalizeVector(List<double> vector)
static List<double> averageEmbeddings(List<List<double>> embeddings)

// Matching
static bool isMatching(
  List<double> e1,
  List<double> e2, {
  double threshold = 0.5,
})
```

## ⚙️ Configuration

### Similarity Threshold
- **Default**: 0.5 (50% similarity required)
- **Strict**: 0.6 (more false rejections, fewer false acceptances)
- **Lenient**: 0.4 (more false acceptances, fewer false rejections)

### Face Quality Requirements
- **Head Pose**: ±40° rotation tolerance
- **Minimum Size**: 100×100 pixels
- **Eye Opening**: > 30% probability for both eyes
- **Anti-Spoofing**: > 0.5 confidence score

### Embedding Dimensions
- **MobileFaceNet**: 192 dimensions
- **Cosine Distance**: Normalized to [0, 1]

## 🔐 Security Considerations

1. **Anti-Spoofing**: Check if face is real using liveness detection
2. **Quality Validation**: Ensure face meets minimum quality standards
3. **Averaging**: Use average of multiple embeddings for robustness
4. **Threshold Management**: Configurable matching threshold
5. **Timestamp**: Record exact time of attendance
6. **Location**: Capture GPS location for verification
7. **Audit Trail**: All records timestamped in Firestore

## 🚀 Performance Optimization

1. **Model Efficiency**: MobileFaceNet optimized for mobile
2. **Image Stream**: Process camera frames efficiently
3. **Firebase**: Indexes on uid, nip, tanggal for fast queries
4. **Caching**: Reuse embeddings for multiple attendance checks
5. **Batch Operations**: Group Firebase writes when possible

## 📊 Example Data

### Sample User Document
```json
{
  "uid": "abc123xyz",
  "nip": "2401234567",
  "nama": "Budi Santoso",
  "role": "guru",
  "schoolLocation": "SMA Negeri 1",
  "isFaceRegistered": true,
  "created_at": "2026-01-15T10:30:00Z",
  "updated_at": "2026-01-20T14:45:00Z"
}
```

### Sample Attendance Record
```json
{
  "uid": "abc123xyz",
  "nip": "2401234567",
  "nama": "Budi Santoso",
  "tanggal": "2026-01-24",
  "jam": "2026-01-24T07:12:33Z",
  "status": "Hadir",
  "lokasi": {"latitude": -7.256, "longitude": 112.748},
  "similarityScore": 0.87,
  "created_at": "2026-01-24T07:12:33Z"
}
```

## 🐛 Troubleshooting

### Face Not Detected
- Ensure adequate lighting
- Move closer to camera (min 100×100 px)
- Face should be directly facing camera

### Low Similarity Score
- Try registration again with better angles
- Ensure consistent lighting
- Update embeddings if appearance changes

### Anti-Spoofing False Positives
- Check camera quality
- Ensure good lighting
- Try with natural lighting instead of artificial

## 📦 Dependencies

- `camera`: Camera access and preview
- `google_mlkit_face_detection`: Face detection
- `tflite_flutter`: TensorFlow Lite model inference
- `image`: Image processing
- `firebase_core`: Firebase initialization
- `cloud_firestore`: Firestore database
- `get`: State management
- `geolocator`: Location services

## 🎓 Next Steps

1. Integrate with attendance marking screen
2. Add face verification during attendance
3. Generate attendance reports
4. Implement admin dashboard
5. Add offline mode support
6. Setup automated cleanup of old records
