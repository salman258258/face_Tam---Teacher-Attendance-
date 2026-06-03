# Quick Start Guide - Face Recognition System

## 🚀 Getting Started

### Step 1: Ensure Dependencies are Installed
All required packages are already in `pubspec.yaml`:
```yaml
camera: ^0.11.2+1
firebase_core: ^4.4.0
cloud_firestore: ^6.1.2
firebase_auth: ^6.1.4
tflite_flutter: ^0.12.1
google_mlkit_face_detection: ^0.13.1
image: ^4.7.2
geolocator: ^14.0.2
```

Run: `flutter pub get`

### Step 2: Initialize Face Recognition Service (in main.dart)
```dart
import 'services/face_recognition_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize Face Recognition Service
  final faceRecognition = FaceRecognitionService();
  await faceRecognition.initialize();
  
  runApp(const MyApp());
}
```

### Step 3: Open Face Registration Screen
```dart
import 'screen/register_face_screen.dart';

// Navigate to registration
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => RegisterFaceScreen(
      uid: 'user_uid_from_firebase',
      nip: '2401234567',
      nama: 'Nama Pengguna',
    ),
  ),
);
```

### Step 4: Verify Face During Attendance
See `USAGE_EXAMPLES.dart` → `ExampleAttendanceVerification` class

## 📁 File Structure

```
lib/
├── services/
│   ├── firebase_service.dart        ✓ Created
│   └── face_recognition_service.dart ✓ Created
├── utils/
│   └── math_utils.dart              ✓ Created
└── screen/
    └── register_face_screen.dart    ✓ Created
```

## 🗄️ Firestore Setup

### Collection 1: `users`
```
Document ID: (Firebase UID)
Fields:
  - uid: string
  - nip: string
  - nama: string
  - role: string (guru, admin, staff)
  - schoolLocation: string
  - isFaceRegistered: boolean
  - created_at: timestamp
  - updated_at: timestamp
```

### Collection 2: `face_embeddings`
```
Document ID: (Firebase UID)
Fields:
  - uid: string
  - embeddings: array of {index, embedding, isAverage}
  - model: string ("mobilefacenet")
  - registered_at: timestamp
  - updated_at: timestamp
```

### Collection 3: `presensi`
```
Document ID: (Auto-generated)
Fields:
  - uid: string
  - nip: string
  - nama: string
  - tanggal: date
  - jam: timestamp
  - status: string (Hadir, Terlambat, Izin, Sakit)
  - lokasi: geopoint
  - similarityScore: number (0-1)
  - created_at: timestamp
```

## 🎯 Feature: 3-Photo Registration

The `RegisterFaceScreen` automatically handles:
1. ✓ Real-time face detection
2. ✓ Quality checking (head pose, size, eye opening)
3. ✓ Anti-spoofing detection
4. ✓ Capturing 3 photos from different angles
5. ✓ Extracting embeddings from each photo
6. ✓ Computing average embedding
7. ✓ Saving all data to Firebase

**User Experience:**
- Camera guide frame appears
- Green border when face is good quality
- Orange border when quality needs improvement
- "Take Photo" button only enabled when quality is good
- Shows 1/3, 2/3, 3/3 progress
- Automatic save and confirmation when 3 photos captured

## 🔍 Feature: Face Verification

During attendance, the system:
1. Captures face from camera
2. Detects face and checks quality
3. Verifies it's a real face (anti-spoofing)
4. Extracts embedding (192D vector)
5. Compares with stored average embedding
6. Calculates cosine similarity (0-1)
7. Marks attendance if similarity > threshold (0.5)
8. Saves similarity score for audit trail

## 📊 Similarity Score Interpretation

- **0.9-1.0**: Perfect match
- **0.7-0.9**: Excellent match
- **0.5-0.7**: Good match
- **0.3-0.5**: Weak match
- **0.0-0.3**: No match

**Default Threshold**: 0.5 (50% similarity required)

## ⚙️ Configuration

### Adjust Matching Threshold
In `FirebaseService` or during attendance check:
```dart
const double threshold = 0.5; // Change to 0.4 or 0.6
if (similarity >= threshold) {
  // Mark attendance
}
```

### Adjust Face Quality Requirements
In `FaceRecognitionService.isFaceQualityGood()`:
```dart
// Head pose tolerance
if (headEulerAngleY!.abs() > 40 || headEulerAngleX!.abs() > 40) {
  // Change 40 to allow more/less head rotation
}

// Minimum face size
if (face.boundingBox.width < 100 || face.boundingBox.height < 100) {
  // Change 100 to require larger/smaller faces
}

// Eye opening
if ((face.leftEyeOpenProbability ?? 0) < 0.3) {
  // Change 0.3 to be stricter/lenient about eye opening
}
```

## 🔐 Security Features

✓ Anti-spoofing detection (detects photos/videos/masks)
✓ Face quality validation
✓ Multiple photo averaging for stability
✓ Configurable similarity threshold
✓ Location tracking with attendance
✓ Timestamp audit trail
✓ User ID verification

## 🎨 UI Components

### RegisterFaceScreen Includes:
- Live camera preview with face guide frame
- Real-time face detection feedback
- Quality status indicator
- Anti-spoofing confidence meter
- Photo capture counter (1/3)
- Progress bar
- Action buttons (Capture, Reset)
- Error/success messages

### Colors:
- Green borders/indicators: Good quality
- Orange: Warning/needs improvement
- Blue: Primary action buttons

## 📱 Testing Checklist

- [ ] Install app on real device (simulators may not have camera)
- [ ] Grant camera permissions
- [ ] Grant location permissions (for attendance)
- [ ] Test face registration with 3 different angles
- [ ] Test attendance marking with registered face
- [ ] Test rejection with unregistered face
- [ ] Check Firestore collections for saved data
- [ ] Verify embeddings are 192-dimensional arrays
- [ ] Test anti-spoofing with photo of face
- [ ] Check similarity scores in attendance records

## 🐛 Common Issues & Solutions

### Camera Not Working
- Ensure `uses-permission` for `CAMERA` in AndroidManifest.xml
- Grant runtime permissions on Android 6+
- Check iOS Info.plist for camera usage permission

### Low Similarity Scores
- Ensure good lighting during registration
- Register from multiple angles
- Update embeddings if appearance changes
- Check that face anti-spoofing passes

### Face Not Detected
- Improve lighting
- Get closer to camera
- Ensure face is directed at camera (not rotated)
- Check minimum face size (100×100 px)

### Firebase Write Failures
- Verify Firestore database rules allow writes
- Check Firebase project is properly configured
- Ensure user is authenticated

## 📚 Reference Documents

- `FACE_RECOGNITION_DOCS.md` - Detailed documentation
- `USAGE_EXAMPLES.dart` - Code examples for common tasks
- `lib/services/firebase_service.dart` - Firebase operations
- `lib/services/face_recognition_service.dart` - Face detection & embeddings
- `lib/utils/math_utils.dart` - Vector math utilities
- `lib/screen/register_face_screen.dart` - Registration UI

## 🎓 Next Steps

1. **Integrate with Login/Registration Flow**
   - After user signs up, navigate to RegisterFaceScreen
   - Set isFaceRegistered = true after successful registration

2. **Create Attendance Screen**
   - Add face capture for attendance
   - Use ExampleAttendanceVerification for verification
   - Display attendance status and similarity score

3. **Add Admin Dashboard**
   - Show all users and registration status
   - Display attendance records
   - Generate reports

4. **Offline Mode**
   - Cache embeddings locally
   - Sync when back online

5. **Performance Optimization**
   - Batch Firestore operations
   - Cache frequently accessed data
   - Optimize image processing

## 📞 Support

For issues or questions:
1. Check `FACE_RECOGNITION_DOCS.md` for detailed API
2. Review `USAGE_EXAMPLES.dart` for code samples
3. Check Firestore Security Rules
4. Ensure all dependencies are correctly installed
5. Test on real device (not simulator)

---

**Created**: 2026-01-29
**Version**: 1.0
**Status**: Ready for Integration
