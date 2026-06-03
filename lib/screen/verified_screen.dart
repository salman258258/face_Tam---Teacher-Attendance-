import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:face_tam/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'dart:convert';
import 'dart:typed_data';

class VerifiedScreen extends StatelessWidget {
  const VerifiedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('face_embeddings')
            .doc(uid)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          final imageBase64 = data['image_base64'];
          Uint8List imageBytes = base64Decode(imageBase64);

          return Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center, // 🔥 penting
      children: [
        const Text(
          "Deteksi wajah",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, color: Colors.green),
        ),

        const SizedBox(height: 20),

        Stack(
          alignment: Alignment.center,
          children: [
            CircleAvatar(
              radius: 80,
              backgroundImage: MemoryImage(imageBytes),
            ),
            const Positioned(
              bottom: 0,
              right: 10,
              child: SuccessCheck(),
            )
          ],
        ),

        const SizedBox(height: 20),

        const Text(
          "Identitas Terverifikasi",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          "Wajahmu telah kami verifikasi",
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 30),

        SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    onPressed: () {
      Get.offAllNamed(AppRoutes.HOME);
    },
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF11680D), // hijau khas kamu
      foregroundColor: Colors.white, // warna text
      elevation: 3,
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12), // 🔥 rounded cakep
      ),
    ),
    child: const Text(
      "Lanjut ke Halaman Utama",
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
)
      ],
    ),
  ),
);
        },
      ),
    );
  }
}

class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key});

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  double scale = 0;
  double opacity = 0;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        scale = 1;
        opacity = 1;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 500),
      opacity: opacity,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 500),
        scale: scale,
        curve: Curves.easeOutBack,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Colors.white),
        ),
      ),
    );
  }
}