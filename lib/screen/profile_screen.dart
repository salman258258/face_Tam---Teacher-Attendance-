import 'dart:convert';
import 'package:face_tam/services/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:face_tam/routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseService _firebaseService = FirebaseService();

  Map<String, dynamic>? _userData;
  String? _imageBase64;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final data = await _firebaseService.getUser(user.uid);
    final faceData =
        await _firebaseService.getFaceEmbedding(user.uid);

    setState(() {
      _userData = data;
      _imageBase64 = faceData?['image_base64']; // 🔥 ambil base64
      _loading = false;
    });
  }

  ImageProvider _getProfileImage() {
    if (_imageBase64 != null && _imageBase64!.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(_imageBase64!));
      } catch (e) {
        return const AssetImage('assets/images/image.png');
      }
    }
    return const AssetImage('assets/images/image.png');
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Get.offAllNamed(AppRoutes.LOGIN);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showChangePasswordDialog() {
  final TextEditingController oldPasswordController =
      TextEditingController();
  final TextEditingController newPasswordController =
      TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// 🔥 ICON
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF11680D).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_reset,
                    color: Color(0xFF11680D),
                    size: 28,
                  ),
                ),

                const SizedBox(height: 12),

                /// 🔥 TITLE
                const Text(
                  "Ganti Password",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  "Masukkan password baru kamu",
                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 20),

                /// 🔥 FIELD OLD PASSWORD
                _inputField(
                  controller: oldPasswordController,
                  label: "Password Lama",
                  icon: Icons.lock_outline,
                ),

                const SizedBox(height: 12),

                /// 🔥 FIELD NEW PASSWORD
                _inputField(
                  controller: newPasswordController,
                  label: "Password Baru",
                  icon: Icons.lock,
                ),

                const SizedBox(height: 12),

                /// 🔥 FIELD CONFIRM
                _inputField(
                  controller: confirmPasswordController,
                  label: "Konfirmasi Password",
                  icon: Icons.verified_user,
                ),

                const SizedBox(height: 20),

                /// 🔥 BUTTON
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text("Batal"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final oldPassword =
                              oldPasswordController.text.trim();
                          final newPassword =
                              newPasswordController.text.trim();
                          final confirmPassword =
                              confirmPasswordController.text.trim();

                          if (oldPassword.isEmpty ||
                              newPassword.isEmpty ||
                              confirmPassword.isEmpty) {
                            _snack("Semua field wajib diisi");
                            return;
                          }

                          if (newPassword.length < 6) {
                            _snack("Password minimal 6 karakter");
                            return;
                          }

                          if (newPassword != confirmPassword) {
                            _snack("Password tidak sama");
                            return;
                          }

                          try {
                            final user =
                                FirebaseAuth.instance.currentUser!;

                            final cred = EmailAuthProvider.credential(
                              email: user.email!,
                              password: oldPassword,
                            );

                            await user
                                .reauthenticateWithCredential(cred);
                            await user.updatePassword(newPassword);

                            Navigator.pop(context);
                            _snack("Password berhasil diperbarui");
                          } on FirebaseAuthException catch (e) {
                            if (e.code == 'wrong-password') {
                              _snack("Password lama salah");
                            } else {
                              _snack("Error: ${e.message}");
                            }
                          } catch (e) {
                            _snack("Gagal update password");
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF11680D),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text("Update",style: TextStyle(color: Colors.black),),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
Widget _inputField({
  required TextEditingController controller,
  required String label,
  required IconData icon,
}) {
  return TextField(
    controller: controller,
    obscureText: true,
    decoration: InputDecoration(
      prefixIcon: Icon(icon, color: const Color(0xFF11680D)),
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18.0, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),

                      const Text(
                        'Profil',
                        style: TextStyle(
                          color: Color(0xFF11680D),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 18),

                      /// 🔥 FOTO DARI BASE64
                      Center(
                        child: CircleAvatar(
                          radius: 54,
                          backgroundImage: _getProfileImage(),
                        ),
                      ),

                      const SizedBox(height: 18),

                      _infoField(
                        'Nama',
                        _userData?['nama'] ??
                            user?.displayName ??
                            '-',
                      ),

                      const SizedBox(height: 12),
                      _infoField(
                        'NIP',
                        _userData?['nip'] ?? '-',
                      ),

                      const SizedBox(height: 12),

                      _infoField(
                        'Password',
                        '••••••••',
                      ),

                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showChangePasswordDialog,
                          label: const Text("Update Password", style: TextStyle(color: Colors.white,fontSize: 14),),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: const Color(0xFF2F6D1F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                       SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _signOut,
                          label: const Text("Log Out", style: TextStyle(color: Colors.white,fontSize: 14),),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: const Color(0xFF2F6D1F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _infoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey.shade100,
          ),
          child: Text(value),
        ),
      ],
    );
  }
}