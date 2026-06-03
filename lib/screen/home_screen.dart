import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:face_tam/screen/presensi_camera_screen.dart';
import 'package:face_tam/services/firebase_service.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'dart:typed_data';

enum PresensiType {
  masuk,
  pulang,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Uint8List? _profileImage;
  late Timer _timer;
  DateTime _now = DateTime.now();

  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _fetchUserData();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _now = DateTime.now();
      });
    });
  }

 Future<void> _fetchUserData() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  // ambil data user
  final userDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();

  // ambil face data (base64)
  final faceDoc = await FirebaseFirestore.instance
      .collection('face_embeddings')
      .doc(user.uid)
      .get();

  Uint8List? imageBytes;

  if (faceDoc.exists && faceDoc.data()?['image_base64'] != null) {
    final base64Str = faceDoc['image_base64'];
    imageBytes = base64Decode(base64Str);
  }

  if (userDoc.exists) {
    setState(() {
      _userData = userDoc.data();
      _profileImage = imageBytes;
    });
  }
}

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _time => '${DateFormat('HH:mm').format(_now)} WIB';
  String get _date => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_now);

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Selamat Pagi";
    if (hour < 17) return "Selamat Siang";
    return "Selamat Malam";
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  children: [

                    // ================= HEADER =================
                    SizedBox(
                      height: screenHeight * 0.50, // responsive
                      child: Stack(
                        children: [

                          Positioned.fill(
                            child: Image.asset(
                              'assets/images/bg_header.png',
                              fit: BoxFit.cover,
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 25, vertical: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                // ================= USER =================
                                Row(
                                  children: [

                                   CircleAvatar(
                                  radius: 20,
                                  backgroundImage: _profileImage != null
                                      ? MemoryImage(_profileImage!)
                                      : const AssetImage('assets/images/image.png')
                                          as ImageProvider,
                                ),

                                    const SizedBox(width: 14),

                                    Expanded(
                                      child: Text(
                                        '$greeting, ${_userData?['nama'] ?? 'User'} 👋',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),  
                                  ],
                                ),

                                SizedBox(height: screenHeight * 0.40 * 0.25),

                                // ================= CARD JAM =================
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 20, horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(26),
                                  ),
                                  child: Column(
                                    children: [

                                      Text(
                                        _time,
                                        style: const TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2F6D1F),
                                        ),
                                      ),

                                      const SizedBox(height: 6),

                                      Text(
                                        _date,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.black54,
                                        ),
                                      ),

                                      const SizedBox(height: 10),

                                      Container(
                                        height: 2,
                                        width: 250,
                                        color: const Color(0xFF2F6D1F),
                                      ),

                                      const SizedBox(height: 20),

                                      const Text(
                                        '08:00 WIB – 16:00 WIB',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2F6D1F),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ================= FITUR =================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          const Text(
                            'Fitur Utama',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2F6D1F),
                            ),
                          ),

                          const SizedBox(height: 16),

                          Row(
                            children: [
                              _featureTile(
                                  Icons.school,
                                  'Presensi\nKedatangan',
                                  PresensiType.masuk),
                              const SizedBox(width: 24),
                              _featureTile(
                                  Icons.home,
                                  'Presensi\nPulang',
                                  PresensiType.pulang),
                            ],
                          ),
                          const SizedBox(height: 40),
                          SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final uid = FirebaseAuth.instance.currentUser!.uid;

                            await FirebaseService().exportPresensiToCSV(uid);
                          },
                          icon: const Icon(Icons.download,color: Colors.white,),
                          label: const Text("Export Rekap Presensi", style: TextStyle(color: Colors.white,fontSize: 16),),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: const Color(0xFF2F6D1F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      )
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _featureTile(
      IconData icon,
      String label,
      PresensiType type) {

    return Expanded(
      child: GestureDetector(
        onTap: () {
          Get.to(() => PresensiCameraScreen(type: type));
        },
        child: Column(
          children: [
            Container(
              width: 120,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 60,
                  color: const Color(0xFF2F6D1F),
                ),
              ),
            ),

            const SizedBox(height: 10),

            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2F6D1F),
              ),
            ),
          ],
        ),
      ),
    );
  }
}