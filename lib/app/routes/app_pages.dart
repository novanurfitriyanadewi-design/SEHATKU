
import 'package:get/get.dart';

import '../bindings/notes_binding.dart';
import '../middlewares/role_middleware.dart';

import '../views/admin/admin_home_page.dart';
import '../views/daftar_catatan_page.dart';
import '../views/dokter/dokter_home_page.dart';
import '../views/dokter/dokter_pending_page.dart';
import '../views/get_started_view.dart';
import '../views/login_gate_view.dart';
import '../views/login_page.dart';
import '../views/onboarding_view.dart';
import '../views/register_dokter_page.dart';
import '../views/register_page.dart';
import '../views/role_picker_page.dart';
import '../views/splash_view.dart';
import '../views/user/user_home_page.dart';
import '../views/user/profil_page.dart';
import '../views/welcome_view.dart';

import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
    ),
    GetPage(
      name: AppRoutes.getStarted,
      page: () => const GetStartedView(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
    ),
    GetPage(
      name: AppRoutes.loginGate,
      page: () => const LoginGateView(),
    ),
    GetPage(
      name: AppRoutes.welcome,
      page: () => const WelcomeView(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterPage(),
    ),
    GetPage(
      name: AppRoutes.registerDokter,
      page: () => const RegisterDokterPage(),
    ),
    GetPage(
      name: AppRoutes.rolePicker,
      page: () => const RolePickerPage(),
    ),
    GetPage(
      name: AppRoutes.catatan,
      page: () => const DaftarCatatanPage(),
      binding: NotesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.adminHome,
      page: () => const AdminHomePage(),
      middlewares: [
        AuthMiddleware(),
        RoleMiddleware('admin'),
      ],
    ),
    GetPage(
      name: AppRoutes.dokterHome,
      page: () => const DokterHomePage(),
      middlewares: [
        AuthMiddleware(),
        RoleMiddleware('dokter'),
      ],
    ),
    GetPage(
      name: AppRoutes.dokterPending,
      page: () => const DokterPendingPage(),
      middlewares: [AuthMiddleware()],
    ),

    // BERANDA PENGGUNA
    GetPage(
      name: AppRoutes.userHome,
      page: () => const UserHomePage(),
      middlewares: [
        AuthMiddleware(),
        RoleMiddleware('user'),
      ],
    ),

    // PROFIL PENGGUNA
    GetPage(
      name: AppRoutes.userProfile,
      page: () => ProfilPage(),
      middlewares: [
        AuthMiddleware(),
        RoleMiddleware('user'),
      ],
    ),
  ];
}
