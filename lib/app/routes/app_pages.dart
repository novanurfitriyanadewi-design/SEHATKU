import 'package:get/get.dart';

import '../views/welcome_view.dart';
import '../views/login_view.dart';
import '../views/home_view.dart';
import '../views/home_test_view.dart';
import '../views/list_item_view.dart';
import '../views/detail_view.dart';
import '../views/settings_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(name: AppRoutes.welcome, page: () => const WelcomeView()),
    GetPage(name: AppRoutes.login, page: () => LoginView()),
    GetPage(name: AppRoutes.home, page: () => const HomeView()),
    GetPage(name: AppRoutes.homeTest, page: () => const HomeTestView()),
    GetPage(name: AppRoutes.activities, page: () => const ListItemView()),
    GetPage(name: AppRoutes.detail, page: () => const DetailView()),
    GetPage(name: AppRoutes.settings, page: () => const SettingsView()),
  ];
}