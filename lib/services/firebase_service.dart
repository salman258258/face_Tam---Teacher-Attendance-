import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class FirebaseService {

  /// ===== CONFIG PRESENSI =====

  static const int jamMasuk = 5;
  //22 //6
  static const int batasTelat = 11;
  static const int jamPulang = 16;
  static const int batasPulang = 20;
  //23 //20

  static const double maxDistanceMeter = 100;
  static const double minSimilarity = 0.70;

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  static const usersCol = 'users';
  static const faceCol = 'face_embeddings';
  static const presensiCol = 'presensi';
  static const schoolCol = 'school_locations';
  
  
Future<void> exportPresensiToCSV(String uid) async {
  final now = DateTime.now();
  final selectedMonth = now.month;
  final selectedYear = now.year;

  /// 🔥 ambil data user (buat createdAt & nama fallback)
  final userData = await getUser(uid);
  final createdAtValue = userData?['created_at'];

  DateTime createdAt;
  if (createdAtValue is Timestamp) {
    createdAt = createdAtValue.toDate();
  } else if (createdAtValue is DateTime) {
    createdAt = createdAtValue;
  } else {
    createdAt = now;
  }

  /// 🔥 range bulan
  final startOfMonth = DateTime(selectedYear, selectedMonth, 1);
  final endOfMonth = DateTime(selectedYear, selectedMonth + 1, 1);

  /// 🔥 ambil data firestore
  final snapshot = await _firestore
      .collection(presensiCol)
      .where('uid', isEqualTo: uid)
      .where('tanggal', isGreaterThanOrEqualTo: startOfMonth)
      .where('tanggal', isLessThan: endOfMonth)
      .get();

  /// 🔥 map by tanggal (yyyy-MM-dd)
  Map<String, Map<String, dynamic>> dataMap = {};

  for (var doc in snapshot.docs) {
    final d = doc.data() as Map<String, dynamic>;
    final tanggal = d['tanggal_hari'];
    dataMap[tanggal] = d;
  }

  List<List<dynamic>> rows = [];

  /// HEADER
  rows.add([
    "Nama",
    "Tanggal",
    "Masuk",
    "Pulang",
    "Keterangan"
  ]);

  /// 🔥 GENERATE HARI DALAM BULAN (SAMA PERSIS KAYA REKAP)
  final first = DateTime(selectedYear, selectedMonth, 1);
  final nextMonth = DateTime(selectedYear, selectedMonth + 1, 1);

  for (var d = first;
      d.isBefore(nextMonth);
      d = d.add(const Duration(days: 1))) {

    /// ❌ skip sebelum akun dibuat
    if (d.isBefore(DateTime(createdAt.year, createdAt.month, createdAt.day))) {
      continue;
    }

    /// ❌ skip minggu (optional, sama kayak UI)
    if (d.weekday == DateTime.sunday) continue;

    final tanggal = DateFormat('yyyy-MM-dd').format(d);
    final data = dataMap[tanggal];

    String nama = userData?['nama'] ?? '-';
    String masuk = '-';
    String pulang = '-';
    String keterangan = 'ALPHA';

    if (data != null) {
      nama = data['nama'] ?? nama;
      masuk = data['masuk'] ?? '-';
      pulang = data['pulang'] ?? '-';

      final status = (data['status'] ?? '').toString();

      if (masuk == '-' && pulang == '-') {
        keterangan = 'ALPHA';
      } else if (pulang == '-') {
        keterangan = 'BELUM PULANG';
      } else {
        keterangan = status.isNotEmpty ? status : 'HADIR';
      }
    }

    rows.add([
      nama,
      DateFormat('d MMM yyyy', 'id_ID').format(d),
      masuk,
      pulang,
      keterangan,
    ]);
  }

  /// 🔥 convert ke CSV
  String csvData = const ListToCsvConverter().convert(rows);

  /// 🔥 simpan file
  final directory = await getTemporaryDirectory();
  final path = "${directory.path}/rekap_${selectedMonth}_${selectedYear}.csv";

  final file = File(path);
  await file.writeAsString(csvData);

  /// 🔥 share
  await Share.shareXFiles(
    [XFile(path)],
    text: "Rekap Presensi ${DateFormat('MMMM yyyy', 'id_ID').format(now)}",
  );
}

  /* ================= AUTH ================= */

  Future<UserCredential> loginWithNip({
    required String nip,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: nip,
      password: password,
    );
  }
  /* ================= USERS ================= */

  Future<Map<String, dynamic>?> getUser(String uid) async {
    final doc = await _firestore.collection(usersCol).doc(uid).get();
    return doc.data();
  }

  /* ================= FACE ================= */
  Future<void> saveFaceEmbedding({
    required String uid,
    required List<double> embeddings,
    required String model,
    required String imageBase64,
  }) async {
    await _firestore.collection(faceCol).doc(uid).set({
      'uid': uid,
      'embeddings': embeddings,
      'model': model,
      'image_base64': imageBase64,
      'registered_at': FieldValue.serverTimestamp(),
    });

    await _firestore.collection(usersCol).doc(uid).update({
      'isFaceRegistered': true,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /* ================= PRESENSI ================= */

 Future<QuerySnapshot> getPresensiHariIni(String uid) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    return await _firestore
        .collection(presensiCol)
        .where('uid', isEqualTo: uid)
        .where('tanggal', isGreaterThanOrEqualTo: start)
        .where('tanggal', isLessThan: end)
        .get();
  }
   /* ================= FACE ================= */

  /// 🔥 SIMPAN FACE (BASE64 VERSION)
  Future<void> saveFace({
    required String uid,
    required File file,
    required List<double> embeddings,
    required String model,
  }) async {

    final bytes = await file.readAsBytes();
    final base64Image = base64Encode(bytes);

    await _firestore.collection(faceCol).doc(uid).set({
      'uid': uid,
      'embeddings': embeddings,
      'model': model,
      'image_base64': base64Image,
      'registered_at': FieldValue.serverTimestamp(),
    });

    await _firestore.collection(usersCol).doc(uid).update({
      'isFaceRegistered': true,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> getFaceEmbedding(String uid) async {
    final doc = await _firestore.collection(faceCol).doc(uid).get();
    return doc.data();
  }

  /// VALIDASI PRESENSI
 Future<String?> validatePresensi({
  required String uid,
  required double distance,
  required double similarity,
  required String type,
}) async {

  final now = DateTime.now();

  /// ambil data presensi hari ini
  final presensi = await getPresensiHariIni(uid);

  /// ambil dokumen hari ini (HARUS 1 DOANG)

  if (presensi.docs.isNotEmpty) {
  }

  /// cek field dengan aman
 bool sudahMasuk = presensi.docs.any(
  (doc) => doc.data().toString().contains('masuk'),
);

bool sudahPulang = presensi.docs.any(
  (doc) => doc.data().toString().contains('pulang'),
);
  /// =======================
  /// VALIDASI JAM
  /// =======================

  if (type == "MASUK") {
    if (now.hour < jamMasuk) return "Belum jam masuk";
    if (now.hour > batasTelat) return "Presensi masuk ditutup";
    if (sudahMasuk) return "Sudah presensi masuk";
  }

  if (type == "PULANG") {
    if (!sudahMasuk) return "Belum presensi masuk";
    if (now.hour < jamPulang) return "Belum waktunya pulang";
    if (now.hour > batasPulang) return "Presensi pulang ditutup";
    if (sudahPulang) return "Sudah presensi pulang";
  }

  /// =======================
  /// VALIDASI LOKASI
  /// =======================

  if (distance > maxDistanceMeter) {
    return "Di luar area sekolah";
  }

  /// =======================
  /// VALIDASI WAJAH
  /// =======================

  if (similarity < minSimilarity) {
    return "Wajah tidak cocok";
  }

  /// =======================
  /// LOLOS SEMUA VALIDASI
  /// =======================

  return null;
}

  /// SIMPAN PRESENSI
 Future<void> savePresensi({
    required String uid,
    required String nip,
    required String nama,
    required String schoolId,
    required GeoPoint lokasi,
    required double distance,
    required double similarityScore,
    required String type,
  }) async {

    final now = DateTime.now();
    final currentHour = now.hour;

    String tanggal = DateFormat('yyyy-MM-dd').format(now);
    String docId = "${uid}_$tanggal";

    final docRef = _firestore.collection(presensiCol).doc(docId);

    if (type == "MASUK") {

  String status =
      currentHour <= batasTelat ? "HADIR" : "TERLAMBAT";

  await docRef.set({
    'uid': uid,
    'nip': nip,
    'nama': nama,
    'school_id': schoolId,
    'tanggal': Timestamp.now(),
    'tanggal_hari': tanggal,

    'type': 'MASUK', // 🔥 TAMBAH INI

    'masuk': DateFormat('HH:mm').format(now),
    'lokasi_masuk': lokasi,
    'distance_masuk': distance,
    'similarity_masuk': similarityScore,
    'status': status,
  }, SetOptions(merge: true));
}

    else if (type == "PULANG") {

      await docRef.set({
        'type': 'PULANG', // 🔥 TAMBAH INI
        'pulang': DateFormat('HH:mm').format(now),
        'lokasi_pulang': lokasi,
        'distance_pulang': distance,
        'similarity_pulang': similarityScore,
      }, SetOptions(merge: true));
    }}

  // =========================
  // ✅ VALIDASI PULANG
  // =========================
  

  /* ================= HISTORY ================= */

  Future<List<QueryDocumentSnapshot>> getHistory1Bulan(String uid) async {

    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);

    final snapshot = await _firestore
        .collection(presensiCol)
        .where('uid', isEqualTo: uid)
        .where('tanggal', isGreaterThanOrEqualTo: firstDay)
        .orderBy('tanggal', descending: true)
        .get();

    return snapshot.docs;
  }

  /* ================= REKAP ================= */

  Future<Map<String, int>> getRekapBulanan(String uid) async {
  final now = DateTime.now();
  final firstDay = DateTime(now.year, now.month, 1);

  final snapshot = await _firestore
      .collection(presensiCol)
      .where('uid', isEqualTo: uid)
      .where('tanggal', isGreaterThanOrEqualTo: firstDay)
      .get();

  int hadir = 0;
  int telat = 0;

  for (var doc in snapshot.docs) {
    final data = doc.data() as Map<String, dynamic>;

    /// ✅ WAJIB ADA MASUK
    if (data['masuk'] == null) continue;

    final status = data['status'] ?? '';

    if (status == "HADIR") hadir++;
    if (status == "TERLAMBAT") telat++;
  }

  /// total hari yang bener-bener ada presensi
  int totalPresensi = hadir + telat;

  /// OPTIONAL: kalau mau tetap pakai hari kerja tetap
  int hariKerja = 22;

  int alpha = hariKerja - totalPresensi;

  /// biar ga minus
  if (alpha < 0) alpha = 0;

  return {
    "hadir": hadir,
    "telat": telat,
    "alpha": alpha,
  };
}
  /* ================= SCHOOL ================= */

  Future<Map<String, dynamic>?> getSchool(String schoolId) async {

    final doc =
        await _firestore.collection(schoolCol).doc(schoolId).get();

    return doc.data();
  }
  }
  