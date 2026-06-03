import 'package:face_tam/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:face_tam/routes/app_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseService _firebaseService = FirebaseService();
bool isLoading = false;
    final nipController = TextEditingController();
    final passwordController = TextEditingController();
    bool isPasswordVisible = false;
    bool rememberMe = false;
    bool get isFormValid =>
      nipController.text.isNotEmpty &&
      passwordController.text.isNotEmpty;

    Future<void> _handleLogin() async {

  if (!isFormValid) {
    Get.snackbar(
      'Form belum lengkap',
      'Masukkan NIP dan password.',
      snackPosition: SnackPosition.BOTTOM,
    );
    return;
  }

  setState(() => isLoading = true);

  try {

    final nip = nipController.text.trim();
    final password = passwordController.text.trim();

    // 🔥 convert NIP ke email firebase
    final email = '$nip@presensi.local';

    final userCredential =
        await _firebaseService.loginWithNip(
      nip: email,
      password: password,
    );
    if (rememberMe) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool("remember_login", true);
    }
    final uid = userCredential.user!.uid;

    final userData = await _firebaseService.getUser(uid);

    if (userData == null) {
      throw Exception('Data user tidak ditemukan');
    }

    final bool isFaceRegistered =
        userData['isFaceRegistered'] ?? false;

    if (isFaceRegistered) {
      Get.offAllNamed(AppRoutes.HOME);
    } else {
      Get.offAllNamed(AppRoutes.REGISTER);
    }

  } on FirebaseAuthException catch (e) {

    String message = '';

    switch (e.code) {
      case 'user-not-found':
        message = 'NIP tidak terdaftar';
        break;

      case 'wrong-password':
        message = 'Password salah';
        break;

      case 'invalid-email':
        message = 'Format akun tidak valid';
        break;

      default:
        message = 'Login gagal,Pastikan NIP dan password benar';
    }

    Get.snackbar(
      'Login gagal',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade100,
      colorText: Colors.red.shade900,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.error_outline, color: Colors.red),
    );

  } catch (e) {

    Get.snackbar(
      'Error',
      e.toString(),
      snackPosition: SnackPosition.BOTTOM,
    );

  } finally {

    setState(() => isLoading = false);

  }
}
@override
void initState() {
  super.initState();
  checkRememberLogin();
}

Future<void> checkRememberLogin() async {

  final prefs = await SharedPreferences.getInstance();
  bool remember = prefs.getBool("remember_login") ?? false;

  if (remember && FirebaseAuth.instance.currentUser != null) {
    Get.offAllNamed(AppRoutes.HOME);
  }

}
   @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 70),

              // Judul kecil
              const Text(
                'Masuk',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF11680D),
                ),
              ),

              const SizedBox(height: 16),

              // Judul besar
              const Text(
                'Masuk untuk melakukan Presensi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 40),

              // Input NIP
              TextField(
            controller: nipController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'NIP',
              isDense: true, // bikin lebih ramping
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12, // ⬅️ kunci utama biar tipis
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),

          const SizedBox(height: 25),

          TextField(
            controller: passwordController,
            obscureText: !isPasswordVisible,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Password',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  isPasswordVisible
                      ? Icons.visibility
                      : Icons.visibility_off,
                  color: Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    isPasswordVisible = !isPasswordVisible;
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 8),

              // Checkbox
              Row(
                children: [
                  Checkbox(
                    activeColor: Color(0xFF11680D),
                value: rememberMe,
                onChanged: (value) {
                  setState(() {
                    rememberMe = value!;
                  });
                },
              ),
                  const Text('Simpan Password',style: TextStyle(fontSize: 12),),
                ],
              ),

              const SizedBox(height: 24),

              // Tombol Masuk
              SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isFormValid && !isLoading
    ? _handleLogin
    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isFormValid ?  Color(0xFF11680D) : Colors.grey.shade300,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Masuk',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }}
  