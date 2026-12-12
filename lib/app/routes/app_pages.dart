import 'package:get/get.dart';

import '../bindings/notes_binding.dart';
import '../middlewares/auth_middleware.dart';
import '../views/daftar_catatan_page.dart';
import '../views/detail_view.dart';
import '../views/home_test_view.dart';
import '../views/home_view.dart';
import '../views/list_item_view.dart';
import '../views/login_page.dart';
import '../views/register_page.dart';
import '../views/settings_view.dart';
import '../views/welcome_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(name: AppRoutes.welcome, page: () => const WelcomeView()),
    GetPage(name: AppRoutes.login, page: () => const LoginPage()),
    GetPage(name: AppRoutes.register, page: () => const RegisterPage()),
    GetPage(
      name: AppRoutes.catatan,
      page: () => const DaftarCatatanPage(),
      binding: NotesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.homeTest,
      page: () => const HomeTestView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.activities,
      page: () => const ListItemView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.detail,
      page: () => const DetailView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsView(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
