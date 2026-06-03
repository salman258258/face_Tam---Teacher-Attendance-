import 'package:face_tam/screen/history_screen.dart';
import 'package:face_tam/screen/home_screen.dart';
import 'package:face_tam/screen/main_screen.dart';
import 'package:face_tam/screen/login_screen.dart';
import 'package:face_tam/screen/onboarding_screen.dart';
import 'package:face_tam/screen/presensi_camera_screen.dart';
import 'package:face_tam/screen/rekap_screen.dart';
import 'package:face_tam/screen/register_face_screen.dart';
import 'package:face_tam/screen/splash_screen.dart';
import 'package:face_tam/screen/register_screen.dart';
import 'package:face_tam/screen/verified_screen.dart';
import 'package:get/get.dart';


class AppRoutes {
  static const SPLASH = '/';
  static const ONBOARDING = '/onboarding';
  static const LOGIN = '/login';
  static const REGISTER = '/register';
  static const REGISTERFACE = '/register_face';
  static const HOME = '/home';
  static const PRESENSI_MASUK = '/presensi_masuk';
  static const PRESENSI_PULANG = '/presensi_pulang';
  static const REKAP = '/rekap';
  static const VERIFIED = '/verified';
  static const HISTORY = '/history';

  static final routes = [
    GetPage(
      name: SPLASH,
      page: () => const SplashScreen(),
    ),
    GetPage(
      name: ONBOARDING,
      page: () => const OnboardingScreen(),
    ),
    GetPage(
      name: LOGIN,
      page: () => const LoginScreen(),
    ),
    GetPage(
      name: REGISTER,
      page: () => const RegisterScreen(),
    ),
    GetPage(
      name: REGISTERFACE,
      page: () => const RegisterFaceScreen(),
    ),
    GetPage(
      name: HOME,
      page: () => const MainScreen(),
    ),
     GetPage(
      name: PRESENSI_MASUK,
      page: () => const PresensiCameraScreen(type: PresensiType.masuk),
    ),
    GetPage(
      name: PRESENSI_PULANG,
      page: () => const PresensiCameraScreen(type: PresensiType.pulang),
    ),
    GetPage(
      name: HISTORY,
      page: () => const HistoryScreen(),
    ),
    GetPage(
      name: REKAP,
      page: () => const RekapScreen(),
    ),
    GetPage(
      name: VERIFIED,
      page: () => const VerifiedScreen(),
    ),
  ];
}
