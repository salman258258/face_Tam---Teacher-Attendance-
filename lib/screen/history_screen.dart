import 'package:face_tam/routes/app_routes.dart';
import 'package:face_tam/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _firestore = FirebaseFirestore.instance;

  int _selectedDayIndex = 6; // last item (today)

  Stream<QuerySnapshot> _historyStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();

    // Firestore requires a composite index for queries with multiple fields
    // (e.g. where(uid) + orderBy(tanggal)). To avoid index creation, we
    // fetch by uid only and sort locally.
    return _firestore
        .collection(FirebaseService.presensiCol)
        .where('uid', isEqualTo: user.uid)
        .snapshots();
  }

  DateTime _extractDate(Map<String, dynamic> data) {
    final t = data['tanggal'];
    if (t is Timestamp) return t.toDate();
    if (t is DateTime) return t;
    return DateTime.now();
  }
  List<DateTime> _getWorkDays() {
  List<DateTime> days = [];
  DateTime current = DateTime.now();

  while (days.length < 7) {
    if (current.weekday != DateTime.sunday) {
      days.insert(0, current);
    }
    current = current.subtract(const Duration(days: 1));
  }

  return days;
}


  @override
  Widget build(BuildContext context) {
    final weekDates = _getWorkDays();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
  children: [
    IconButton(
      onPressed: () {
        Get.offAllNamed(AppRoutes.HOME);
      },
      icon: const Icon(
        Icons.arrow_back,
        color: Color(0xFF11680D),
      ),
    ),

    const SizedBox(width: 8),

    const Text(
      'History Presensi',
      style: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Color(0xFF11680D),
      ),
    ),
  ],
),
              const SizedBox(height: 12),
              // small date pills sample (static for now)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(weekDates.length, (i) {
                    final d = weekDates[i];
                    final isSelected = i == _selectedDayIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedDayIndex = i),
                        child: Chip(
                          label: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateFormat('d').format(d),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                DateFormat('EEE', 'id_ID').format(d),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          backgroundColor:
                              isSelected
                                  ? const Color(0xFF11680D)
                                  : Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                          side: BorderSide(color: Colors.grey.shade300),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 18),

              Expanded(
  child: StreamBuilder<QuerySnapshot>(
    stream: _historyStream(),
    builder: (context, snapshot) {

      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      if (snapshot.hasError) {
        return Center(
          child: Text('Terjadi kesalahan: ${snapshot.error}'),
        );
      }

      final docs = snapshot.data?.docs ?? [];

      if (docs.isEmpty) {
        return const Center(
          child: Text('Belum ada history presensi'),
        );
      }

      final weekDates = _getWorkDays();

      final recordsByDay = <DateTime, Map<String, dynamic>>{};

      for (final d in docs) {

        final data = d.data() as Map<String, dynamic>;
        final date = _extractDate(data);

        final key = DateTime(date.year, date.month, date.day);

        recordsByDay[key] = {
          'masuk': data['masuk'],
          'pulang': data['pulang'],

          'lokasi_masuk': data['lokasi_masuk'],
          'lokasi_pulang': data['lokasi_pulang'],

          'distance_masuk': data['distance_masuk'] ?? 0,
          'distance_pulang': data['distance_pulang'] ?? 0,

          'similarity_masuk': data['similarity_masuk'] ?? 0,
          'similarity_pulang': data['similarity_pulang'] ?? 0,
        };
      }

      final selectedDate = weekDates[_selectedDayIndex];

      final selectedKey = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
      );

      final record = recordsByDay[selectedKey];

      final masuk = record == null
          ? null
          : {
              'jam': record['masuk'],
              'lokasi': record['lokasi_masuk'],
              'distance': record['distance_masuk'],
              'similarity': record['similarity_masuk'],
            };

      final pulang = record == null
          ? null
          : {
              'jam': record['pulang'],
              'lokasi': record['lokasi_pulang'],
              'distance': record['distance_pulang'],
              'similarity': record['similarity_pulang'],
            };
      if (record == null) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.info_outline, size: 60, color: Colors.grey),
        const SizedBox(height: 12),
        const Text(
          "Anda Belum Melakukan Presensi hari ini",
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      ],
    ),
  );
}
      return SingleChildScrollView(
        controller: ScrollController(),
        child: Column(
          children: [
            _recordCard(selectedDate, masuk, 'MASUK'),
            const SizedBox(height: 12),
            _recordCard(selectedDate, pulang, 'PULANG'),
          ],
        ),
      );
    },
  ),
),
    SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          Get.toNamed(AppRoutes.PRESENSI_MASUK);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange, // biar beda dikit
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 12.0),
          child: Text(
            'Presensi Sekarang',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),

    const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.toNamed(AppRoutes.REKAP);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF11680D),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text(
                      'Lihat Rekap Presensi',
                      style: TextStyle(fontWeight: FontWeight.w600,color: Colors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recordCard(
  DateTime date,
  Map<String, dynamic>? record,
  String type,
) {
  final hasRecord = record != null;
  final statusText = hasRecord ? 'Hadir' : 'Absen';

  /// 🔥 SAFE DATA
  GeoPoint? lokasi = record?['lokasi'] as GeoPoint?;
  double? similarity = (record?['similarity'] as num?)?.toDouble();
  double? distance = (record?['distance'] as num?)?.toDouble();

  return Card(
    color: const Color(0xFF11680D),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type == 'MASUK' ? 'Presensi Datang' : 'Presensi Pulang',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),

          Text(
            DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date),
            style: const TextStyle(color: Colors.white),
          ),

          const SizedBox(height: 12),
          const Divider(color: Colors.white70),

          const SizedBox(height: 8),
          const Text('Status', style: TextStyle(color: Colors.white70)),

          const SizedBox(height: 4),
          Text(
            statusText,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),

          if (hasRecord) ...[
            const SizedBox(height: 6),

            Text(
              'Jam: ${record?['jam'] ?? '-'}',
              style: const TextStyle(color: Colors.white70),
            ),

            const SizedBox(height: 8),

            /// 🔥 LOKASI (AMAN)
            Text(
              lokasi != null
                  ? 'Longitude: ${lokasi.longitude.toStringAsFixed(6)}'
                  : 'Longitude: -',
              style: const TextStyle(color: Colors.white),
            ),

            Text(
              lokasi != null
                  ? 'Latitude: ${lokasi.latitude.toStringAsFixed(6)}'
                  : 'Latitude: -',
              style: const TextStyle(color: Colors.white),
            ),

            /// 🔥 SIMILARITY
            Text(
              similarity != null
                  ? 'Similarity: ${(similarity * 100).toStringAsFixed(2)}%'
                  : 'Similarity: -',
              style: const TextStyle(color: Colors.white),
            ),

            /// 🔥 DISTANCE
            Text(
              distance != null
                  ? 'Distance: ${distance.toStringAsFixed(2)} meter'
                  : 'Distance: -',
              style: const TextStyle(color: Colors.white),
            ),
          ]
        ],
      ),
    ),
  );
}}