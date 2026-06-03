# Visual Architecture & Data Flow Guide

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Flutter App                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌──────────────────┐      ┌──────────────────┐                     │
│  │  Screens         │      │  Controllers     │                     │
│  │  - RegisterFace  │◄────►│  - Face Logic    │                     │
│  │  - Attendance    │      │  - Attendance    │                     │
│  │  - Dashboard     │      │                  │                     │
│  └────────┬─────────┘      └────────┬─────────┘                     │
│           │                         │                               │
│           └────────────┬────────────┘                               │
│                        │                                            │
│           ┌────────────▼──────────────┐                             │
│           │      Services             │                             │
│           │  ┌───────────────────┐    │                             │
│           │  │ FaceRecognition   │    │                             │
│           │  │ - detectFaces()   │    │                             │
│           │  │ - extractEmbed()  │    │                             │
│           │  │ - isFaceReal()    │    │                             │
│           │  └─────────┬─────────┘    │                             │
│           │            │              │                             │
│           │  ┌─────────▼─────────┐    │                             │
│           │  │ Firebase Service  │    │                             │
│           │  │ - saveEmbedding() │    │                             │
│           │  │ - saveAttend()    │    │                             │
│           │  │ - getUser()       │    │                             │
│           │  └─────────┬─────────┘    │                             │
│           │            │              │                             │
│           │  ┌─────────▼─────────┐    │                             │
│           │  │ Math Utils        │    │                             │
│           │  │ - cosineSimilar() │    │                             │
│           │  │ - avgEmbedding()  │    │                             │
│           │  │ - isMatching()    │    │                             │
│           │  └───────────────────┘    │                             │
│           │                           │                             │
│           └────────────┬──────────────┘                             │
│                        │                                            │
│           ┌────────────▼──────────────┐                             │
│           │      ML Models (TFLite)   │                             │
│           │  ┌────────────────────┐   │                             │
│           │  │ MobileFaceNet      │   │  192D Embeddings            │
│           │  │ (112×112 input)    │   │                             │
│           │  └────────────────────┘   │                             │
│           │  ┌────────────────────┐   │                             │
│           │  │ FaceAntiSpoofing   │   │  Real/Fake Detection        │
│           │  │ (256×256 input)    │   │                             │
│           │  └────────────────────┘   │                             │
│           │                           │                             │
│           └────────────┬──────────────┘                             │
│                        │                                            │
│           ┌────────────▼──────────────┐                             │
│           │  Google ML Kit            │                             │
│           │  Face Detection Module    │                             │
│           │  - Face bounding box      │                             │
│           │  - Head pose              │                             │
│           │  - Eye openness           │                             │
│           │  - Landmarks              │                             │
│           └────────────┬──────────────┘                             │
│                        │                                            │
└────────────────────────┼────────────────────────────────────────────┘
                         │
           ┌─────────────▼─────────────┐
           │    Firebase Services      │
           │  ┌───────────────────┐    │
           │  │ Firestore         │    │
           │  │ - users           │    │
           │  │ - face_embeddings │    │
           │  │ - presensi        │    │
           │  └───────────────────┘    │
           │                           │
           │  ┌───────────────────┐    │
           │  │ Firebase Auth     │    │
           │  │ - Authentication  │    │
           │  │ - UID management  │    │
           │  └───────────────────┘    │
           │                           │
           └───────────────────────────┘
```

---

## 🔄 Registration Data Flow

```
START
  │
  ├─► Initialize
  │   • Open Camera (Front-facing)
  │   • Load ML Models (MobileFaceNet, AntiSpoofing, MLKit)
  │   • Create FaceRecognitionService instance
  │
  ├─► Real-time Face Detection Loop
  │   • Process camera frames
  │   • Detect faces using Google ML Kit
  │   • Check face quality
  │   • Show visual feedback (green/orange border)
  │
  ├─► User Captures Photo 1
  │   • Take snapshot from camera
  │   • Decode image (get RGB data)
  │   • Detect face in photo
  │   • Check quality (pose, size, eyes)
  │   • ✓ Quality OK?
  │   │  Yes ► Extract face region (crop)
  │   │        Check anti-spoofing (TFLite model)
  │   │        ✓ Real face?
  │   │         Yes ► Resize to 112×112
  │   │              Run MobileFaceNet inference
  │   │              Get 192D embedding vector
  │   │              Normalize embedding
  │   │              Store in _capturedEmbeddings[0]
  │   │              UI shows: Photo 1/3 ✓
  │   │
  │   │  No  ► Show error message
  │   │        Retry capture
  │   │
  │   └─ No ► Show error message
  │         Retry capture
  │
  ├─► User Captures Photo 2 (Different Angle)
  │   • Repeat Photo 1 process
  │   • Store in _capturedEmbeddings[1]
  │   • UI shows: Photo 2/3 ✓
  │
  ├─► User Captures Photo 3 (Different Angle)
  │   • Repeat Photo 1 process
  │   • Store in _capturedEmbeddings[2]
  │   • UI shows: Photo 3/3 ✓
  │
  ├─► Calculate Average Embedding
  │   • For each dimension i from 0 to 191:
  │   •   average[i] = (emb1[i] + emb2[i] + emb3[i]) / 3
  │   • Normalize average embedding
  │
  ├─► Prepare Data for Firebase
  │   • embedding1: {index: 1, embedding: [...192...]}
  │   • embedding2: {index: 2, embedding: [...192...]}
  │   • embedding3: {index: 3, embedding: [...192...]}
  │   • average:    {index: 0, embedding: [...192...], isAverage: true}
  │
  ├─► Save to Firestore
  │   • face_embeddings/{uid}
  │   │   ├─ uid: "Firebase_UID"
  │   │   ├─ embeddings: [emb1, emb2, emb3, average]
  │   │   ├─ model: "mobilefacenet"
  │   │   ├─ registered_at: now()
  │   │   └─ updated_at: now()
  │   │
  │   • users/{uid}
  │   │   ├─ isFaceRegistered: true
  │   │   └─ updated_at: now()
  │
  ├─► Show Success Dialog
  │   • Display confirmation message
  │   • Navigate back to previous screen
  │
  END
```

---

## 👤 Attendance Verification Flow

```
START (Attendance Screen)
  │
  ├─► Capture Face from Camera
  │   • Get single frame from camera
  │   • Convert to image format
  │
  ├─► Detect Face (Google ML Kit)
  │   • Process image with MLKit FaceDetector
  │   • Get face bounding box, landmarks, pose
  │   │
  │   ├─ No face detected? → Error: "Wajah tidak terdeteksi"
  │   │
  │   └─ Face detected ✓
  │
  ├─► Check Face Quality
  │   • Head pose: |yaw| < 40° and |pitch| < 40°
  │   • Size: width > 100 and height > 100
  │   • Eye openness: left > 0.3 and right > 0.3
  │   │
  │   ├─ Quality not good? → Error: "Kualitas wajah kurang"
  │   │
  │   └─ Quality good ✓
  │
  ├─► Crop Face Region
  │   • Extract face area from full image
  │   • Coordinates from bounding box
  │
  ├─► Anti-Spoofing Check (TFLite)
  │   • Resize face to 256×256
  │   • Run FaceAntiSpoofing model
  │   • Get [fake_prob, real_prob]
  │   │
  │   ├─ real_prob < 0.5? → Error: "Wajah palsu terdeteksi"
  │   │
  │   └─ real_prob ≥ 0.5 ✓ (Show meter: 0-100%)
  │
  ├─► Extract Face Embedding (MobileFaceNet)
  │   • Resize to 112×112
  │   • Normalize pixel values
  │   • Run MobileFaceNet inference
  │   • Get 192D embedding vector
  │   • Normalize to unit length
  │
  ├─► Retrieve Stored Average Embedding
  │   • Get face_embeddings/{uid}
  │   • Find embedding with isAverage: true
  │   • stored_embedding = [...192...]
  │
  ├─► Calculate Cosine Similarity
  │   • similarity = dot_product(current, stored) / (|current| × |stored|)
  │   • Range: 0.0 to 1.0
  │   │
  │   • 0.9-1.0: Perfect match ████████░░ 95%
  │   • 0.7-0.9: Excellent      ████░░░░░░ 85%
  │   • 0.5-0.7: Good           ██░░░░░░░░ 65%
  │   • 0.3-0.5: Weak           █░░░░░░░░░ 45%
  │   • 0.0-0.3: No match       ░░░░░░░░░░ 15%
  │
  ├─► Check Threshold
  │   • threshold = 0.5 (configurable)
  │   │
  │   ├─ similarity ≥ 0.5? ✓ MATCH
  │   │  │
  │   │  ├─► Get Current Location (Geolocator)
  │   │  │   • Latitude, Longitude
  │   │  │
  │   │  ├─► Get User Data (Firebase)
  │   │  │   • uid, nip, nama
  │   │  │
  │   │  ├─► Record Attendance (Firestore)
  │   │  │   • uid: "Firebase_UID"
  │   │  │   • nip: "2401234567"
  │   │  │   • nama: "Budi Santoso"
  │   │  │   • tanggal: "2026-01-24"
  │   │  │   • jam: Timestamp.now()
  │   │  │   • status: "Hadir"
  │   │  │   • lokasi: GeoPoint(lat, lng)
  │   │  │   • similarityScore: 0.87
  │   │  │   • created_at: now()
  │   │  │
  │   │  └─► Show Success
  │   │      "Presensi berhasil dicatat (87%)"
  │   │
  │   │
  │   └─ similarity < 0.5? ✗ NO MATCH
  │      │
  │      └─► Show Error
  │          "Wajah tidak sesuai. Coba lagi (32%)"
  │
  END
```

---

## 📊 Similarity Score Examples

```
PERFECT MATCH: 0.95
Same person, same conditions
████████████████████ 95%

EXCELLENT MATCH: 0.85
Same person, slightly different lighting
████████████████░░░░ 85%

GOOD MATCH: 0.65
Same person, different angle or expression
████████████░░░░░░░░ 65%

WEAK MATCH: 0.45
Different person, similar features
████████░░░░░░░░░░░░ 45%

NO MATCH: 0.15
Completely different person
████░░░░░░░░░░░░░░░░ 15%

THRESHOLD LINE: 0.50 ─────────
                      │
                Accepted ✓ │ Rejected ✗
```

---

## 💾 Firestore Data Structure

```
Firestore
│
├─ users (Collection)
│  │
│  └─ abc123xyz (Document - UID)
│     ├─ uid: "abc123xyz"
│     ├─ nip: "2401234567"
│     ├─ nama: "Budi Santoso"
│     ├─ role: "guru"
│     ├─ schoolLocation: "SMA Negeri 1"
│     ├─ isFaceRegistered: true
│     ├─ created_at: 2026-01-15T10:30:00Z
│     └─ updated_at: 2026-01-20T14:45:00Z
│
├─ face_embeddings (Collection)
│  │
│  └─ abc123xyz (Document - UID)
│     ├─ uid: "abc123xyz"
│     ├─ embeddings: (Array)
│     │  ├─ [0] {
│     │  │    index: 1,
│     │  │    embedding: [0.23, -0.15, 0.87, ..., +191 more]
│     │  │ }
│     │  ├─ [1] {
│     │  │    index: 2,
│     │  │    embedding: [0.24, -0.16, 0.86, ..., +191 more]
│     │  │ }
│     │  ├─ [2] {
│     │  │    index: 3,
│     │  │    embedding: [0.22, -0.14, 0.88, ..., +191 more]
│     │  │ }
│     │  └─ [3] {
│     │       index: 0,
│     │       embedding: [0.23, -0.15, 0.87, ..., +191 more],
│     │       isAverage: true
│     │     }
│     ├─ model: "mobilefacenet"
│     ├─ registered_at: 2026-01-15T10:35:00Z
│     └─ updated_at: 2026-01-20T14:45:00Z
│
└─ presensi (Collection)
   │
   ├─ auto_id_1 (Document)
   │  ├─ uid: "abc123xyz"
   │  ├─ nip: "2401234567"
   │  ├─ nama: "Budi Santoso"
   │  ├─ tanggal: "2026-01-24"
   │  ├─ jam: 2026-01-24T07:12:33Z
   │  ├─ status: "Hadir"
   │  ├─ lokasi: GeoPoint(-7.256, 112.748)
   │  ├─ similarityScore: 0.87
   │  └─ created_at: 2026-01-24T07:12:33Z
   │
   ├─ auto_id_2 (Document)
   │  ├─ uid: "abc123xyz"
   │  ├─ nip: "2401234567"
   │  ├─ nama: "Budi Santoso"
   │  ├─ tanggal: "2026-01-25"
   │  ├─ jam: 2026-01-25T07:15:45Z
   │  ├─ status: "Hadir"
   │  ├─ lokasi: GeoPoint(-7.256, 112.748)
   │  ├─ similarityScore: 0.91
   │  └─ created_at: 2026-01-25T07:15:45Z
   │
   └─ auto_id_3 (Document)
      ├─ uid: "abc123xyz"
      ├─ nip: "2401234567"
      ├─ nama: "Budi Santoso"
      ├─ tanggal: "2026-01-26"
      ├─ jam: 2026-01-26T08:05:12Z
      ├─ status: "Terlambat"
      ├─ lokasi: GeoPoint(-7.256, 112.748)
      ├─ similarityScore: 0.85
      └─ created_at: 2026-01-26T08:05:12Z
```

---

## 🔐 Security Layers

```
┌──────────────────────────────────────────────────────────┐
│ Application Layer (Flutter)                              │
│ • User authentication (Firebase Auth)                    │
│ • Session management                                     │
└───────────────────┬──────────────────────────────────────┘
                    │
┌───────────────────▼──────────────────────────────────────┐
│ Data Validation Layer                                     │
│ • Input validation                                        │
│ • Face quality checks                                     │
│ • Anti-spoofing verification                             │
│ • Similarity threshold checking                          │
└───────────────────┬──────────────────────────────────────┘
                    │
┌───────────────────▼──────────────────────────────────────┐
│ Firestore Security Rules Layer                           │
│ • UID-based access control                               │
│ • Collection-level permissions                           │
│ • Document-level permissions                             │
│ • Field-level validation                                 │
│ • Admin-only operations                                  │
└───────────────────┬──────────────────────────────────────┘
                    │
┌───────────────────▼──────────────────────────────────────┐
│ Firebase Authentication Layer                            │
│ • UID verification                                        │
│ • Custom claims (admin flag)                             │
│ • Token validation                                        │
└───────────────────┬──────────────────────────────────────┘
                    │
┌───────────────────▼──────────────────────────────────────┐
│ Data Encryption Layer (Firebase)                         │
│ • At-rest encryption                                      │
│ • TLS encryption in transit                              │
│ • Secure API endpoints                                   │
└──────────────────────────────────────────────────────────┘
```

---

## 📈 Performance Metrics

```
OPERATION                  TIME          NOTES
─────────────────────────────────────────────────────────
Face Detection             50-100ms      Real-time, per frame
Embedding Extraction       200-300ms     Per photo
Anti-Spoofing Check        100-150ms     Per photo
Similarity Calculation     <1ms          Very fast
Firestore Write            1-2s          Network dependent
Firestore Read             500-800ms     Network dependent
Registration (3 photos)    15-20s        Total end-to-end
Attendance Mark            2-3s          Total including network

STORAGE ESTIMATES
─────────────────────────────────────────────────────────
Per User (embeddings)      ~20 KB        (4 × 192 float32)
Per Attendance Record      ~1 KB         (metadata + score)
1000 Users Face Data       ~20 MB
1000 Users × 365 Days      ~365 MB       (1 attendance/day)
```

---

## 🎨 UI State Machine

```
RegisterFaceScreen States

START
  │
  ├─ INIT
  │  • Camera initializing
  │  • Models loading
  │  • Show: Loading spinner
  │  │
  │  └─► READY
  │      │
  │      └─ READY (Waiting for capture)
  │         • Camera running
  │         • Face detection active
  │         • Show: Guide frame + instructions
  │         │
  │         ├─► NO_FACE
  │         │   • No face in frame
  │         │   • Border: gray/white
  │         │   • Message: "Wajah tidak terdeteksi"
  │         │   • Button: disabled
  │         │   │
  │         │   └─► READY
  │         │
  │         ├─► LOW_QUALITY
  │         │   • Face detected but quality poor
  │         │   • Border: orange
  │         │   • Message: "Hadapkan wajah ke depan" / etc
  │         │   • Button: disabled
  │         │   │
  │         │   └─► READY
  │         │
  │         ├─► GOOD_QUALITY
  │         │   • Face detected and quality good
  │         │   • Border: green
  │         │   • Message: "Siap untuk capture!"
  │         │   • Button: enabled
  │         │   │
  │         │   ├─► CAPTURING (Photo 1)
  │         │   │   • Show: Processing...
  │         │   │   • Extract embedding 1
  │         │   │   • Check anti-spoofing
  │         │   │   │
  │         │   │   ├─► SPOOF_DETECTED
  │         │   │   │   • Error: "Wajah palsu"
  │         │   │   │   • Return to READY
  │         │   │   │
  │         │   │   └─► PHOTO_1_SAVED
  │         │   │       • Show: "Foto 1/3 ✓"
  │         │   │       • Progress: 1/3
  │         │   │       • Return to READY
  │         │   │
  │         │   ├─► CAPTURING (Photo 2)
  │         │   │   • Similar to Photo 1
  │         │   │   │
  │         │   │   └─► PHOTO_2_SAVED
  │         │   │       • Show: "Foto 2/3 ✓"
  │         │   │       • Progress: 2/3
  │         │   │
  │         │   └─► CAPTURING (Photo 3)
  │         │       • Similar to Photo 1
  │         │       │
  │         │       └─► PHOTO_3_SAVED
  │         │           • Calculate average
  │         │           • Prepare data
  │         │           │
  │         │           └─► SAVING
  │         │               • Upload to Firebase
  │         │               • Show: Progress...
  │         │               │
  │         │               └─► SUCCESS
  │         │                   • Show: Success dialog
  │         │                   • Auto-close after 2s
  │         │                   │
  │         │                   └─ END (Navigate back)

ERROR States (Any point):
  │
  ├─► CAMERA_ERROR
  │   • Show: "Gagal inisialisasi kamera"
  │   • Button: Back/Retry
  │
  ├─► MODEL_ERROR
  │   • Show: "Gagal memuat model ML"
  │   • Button: Back/Retry
  │
  ├─► FIREBASE_ERROR
  │   • Show: "Gagal menyimpan data"
  │   • Button: Retry/Back
  │
  └─► NETWORK_ERROR
      • Show: "Koneksi internet tidak stabil"
      • Button: Retry/Back
```

---

This visual guide helps understand:
- ✅ System architecture
- ✅ Data flows
- ✅ Firestore structure
- ✅ Security layers
- ✅ Performance expectations
- ✅ UI state transitions
