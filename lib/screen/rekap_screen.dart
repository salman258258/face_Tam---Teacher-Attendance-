import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:face_tam/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RekapScreen extends StatefulWidget {
  const RekapScreen({super.key});

  @override
  State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _firebaseService = FirebaseService();

  late DateTime _selectedDate;
  late int _selectedMonth; // 1-12
  late int _selectedYear;

  DateTime? _createdAt;

  List<Map<String, dynamic>> _records = [];
  bool _loading = true;

  final List<String> _months = const [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final List<int> _years = const [
    2026,
    2027,
    2028,
    2029,
    2030,
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _selectedMonth = _selectedDate.month;
    _selectedYear = _selectedDate.year;
    _loadUserMeta();
  }

  Future<void> _loadUserMeta() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _createdAt = DateTime.now();
      });
      return;
    }

    final data = await _firebaseService.getUser(user.uid);
    final createdAtValue = data?['created_at'];
    DateTime createdAt;
    if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAt = createdAtValue;
    } else {
      createdAt = DateTime.now();
    }

    setState(() {
      _createdAt = createdAt;

      // Ensure initial selection is within available range.
      if (_selectedYear < _createdAt!.year) {
        _selectedYear = _createdAt!.year;
      }
      if (_selectedYear == _createdAt!.year && _selectedMonth < _createdAt!.month) {
        _selectedMonth = _createdAt!.month;
      }
    });

    await _fetchRecords();
  }

  Future<void> _fetchRecords() async {
    setState(() => _loading = true);

    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _records = [];
        _loading = false;
      });
      return;
    }

    if (_createdAt == null) {
      // wait until we know when the account was created
      setState(() => _loading = false);
      return;
    }

    // Determine date range for the selected month (respecting account creation)
    final startOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
    final endOfMonth = DateTime(_selectedYear, _selectedMonth + 1, 1);

    // Load all presensi for the user, then filter locally (avoids composite index requirement)
    final q = await _firestore
        .collection(FirebaseService.presensiCol)
        .where('uid', isEqualTo: user.uid)
        .get();

    final records = q.docs
        .map((d) {
          final data = d.data();
          return {
            'tanggal': data['tanggal'],
            'status': data['status'] ?? '-',
            'masuk': data['masuk'],
            'pulang': data['pulang'],
          };
        })
        .where((r) {
          final t = r['tanggal'];
          DateTime? dt;
          if (t is Timestamp) dt = t.toDate();
          if (t is DateTime) dt = t;
          if (dt == null) return false;

          // Ensure we never show data before account creation
          final createdAt = _createdAt ?? DateTime.now();
          if (dt.isBefore(DateTime(createdAt.year, createdAt.month, createdAt.day))) {
            return false;
          }

          // Only show records within the selected month
          return !dt.isBefore(startOfMonth) && dt.isBefore(endOfMonth);
        })
        .toList();

    // Order by date (ascending) for consistent table display
    records.sort((a, b) {
      DateTime da;
      DateTime db;
      final ta = a['tanggal'];
      final tb = b['tanggal'];
      if (ta is Timestamp) {
        da = ta.toDate();
      } else if (ta is DateTime) {
        da = ta;
      } else {
        da = DateTime(1970);
      }
      if (tb is Timestamp) {
        db = tb.toDate();
      } else if (tb is DateTime) {
        db = tb;
      } else {
        db = DateTime(1970);
      }
      return da.compareTo(db);
    });

    setState(() {
      _records = records;
      _loading = false;
    });
  }

  List<DateTime> _daysInMonth(int year, int month) {
  final first = DateTime(year, month, 1);
  final nextMonth = (month < 12)
      ? DateTime(year, month + 1, 1)
      : DateTime(year + 1, 1, 1);

  final createdAt = _createdAt ?? DateTime.now();

  final days = <DateTime>[];

  for (var d = first; d.isBefore(nextMonth); d = d.add(const Duration(days: 1))) {

    /// 🔥 SKIP sebelum user daftar
    if (d.isBefore(DateTime(createdAt.year, createdAt.month, createdAt.day))) {
      continue;
    }

    /// 🔥 SKIP minggu (optional, lu udah bener)
    if (d.weekday == DateTime.sunday) continue;

    days.add(d);
  }

  return days;
}

  String _statusForDay(DateTime day) {
  final record = _recordForDay(day);

  if (record == null) return 'ALPHA';

  final masuk = record['masuk'];
  final pulang = record['pulang'];
  final status = record['status'] ?? '-';

  if (masuk == null && pulang == null) {
    return 'ALPHA';
  }

  if (pulang == null) {
    return 'BELUM PULANG';
  }

  return status.isNotEmpty ? status : 'HADIR'; // HADIR / TERLAMBAT
}
 String _timeFormat(dynamic time) {

  if (time == null) return '-';

  // kalau String langsung return
  if (time is String) return time;

  if (time is Timestamp) {
    return DateFormat('HH:mm').format(time.toDate());
  }

  if (time is DateTime) {
    return DateFormat('HH:mm').format(time);
  }

  return '-';
}
Map<String, dynamic>? _recordForDay(DateTime day) {
  try {
    return _records.firstWhere((r) {
      final t = r['tanggal'];

      DateTime? dt;

      if (t is Timestamp) dt = t.toDate();
      if (t is DateTime) dt = t;

      if (dt == null) return false;

      return DateTime(dt.year, dt.month, dt.day) ==
          DateTime(day.year, day.month, day.day);
    });
  } catch (_) {
    return null;
  }
}

  @override
  Widget build(BuildContext context) {
    final days = _daysInMonth(_selectedYear, _selectedMonth);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap Absensi'),
        backgroundColor: const Color(0xFF11680D),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _selectedMonth,
                      decoration: const InputDecoration(
                        labelText: 'Bulan',
                        border: OutlineInputBorder(),
                      ),
                      items: List.generate(
                        _months.length,
                        (index) => DropdownMenuItem(
                          value: index + 1,
                          child: Text(_months[index]),
                        ),
                      ),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedMonth = value);
                        _fetchRecords();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _selectedYear,
                      decoration: const InputDecoration(
                        labelText: 'Tahun',
                        border: OutlineInputBorder(),
                      ),
                      items: _years
                          .map((y) => DropdownMenuItem(value: y, child: Text(y.toString())))
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedYear = value);
                        _fetchRecords();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
             Expanded(
  child: _loading
      ? const Center(child: CircularProgressIndicator())
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              dataRowHeight: 48,
              headingRowHeight: 50,
              columnSpacing: 24,
              columns: const [
                DataColumn(label: Text('No')),
                DataColumn(label: Text('Tanggal')),
                DataColumn(label: Text('Masuk')),
                DataColumn(label: Text('Pulang')),
                DataColumn(label: Text('Status')),
              ],
              rows: List.generate(
                days.length,
                (index) {
                  final day = days[index];
                  final record = _recordForDay(day);

                  final masuk = _timeFormat(record?['masuk']);
                  final pulang = _timeFormat(record?['pulang']);

                  return DataRow(
                    cells: [
                      DataCell(Text((index + 1).toString())),
                      DataCell(Text(
                          DateFormat('d MMM yyyy', 'id_ID').format(day))),
                      DataCell(Text(masuk)),
                      DataCell(Text(pulang)),
                      DataCell(Text(_statusForDay(day))),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
)
            ],
          ),
        ),
      ),
    );
  }
}
