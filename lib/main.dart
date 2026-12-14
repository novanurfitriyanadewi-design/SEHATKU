import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'app/controllers/auth_controller.dart';
import 'app/controllers/theme_controller.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_colors.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase sesuai platform (Android, Web, iOS, dll)
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  await GetStorage.init();
  final authController = Get.put(AuthController(), permanent: true);
  await authController.loadToken();

  final themeController = Get.put(ThemeController());
  runApp(
    SehatKuApp(
      themeController: themeController,
      initialRoute: AppRoutes.splash,
    ),
  );
}

class SehatKuApp extends StatelessWidget {
  final ThemeController themeController;
  final String initialRoute;
  const SehatKuApp({
    super.key,
    required this.themeController,
    this.initialRoute = AppRoutes.splash,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() => GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SehatKu',
          initialRoute: initialRoute,
          getPages: AppPages.pages,
          themeMode:
              themeController.isDark.value ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: AppColors.background,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              brightness: Brightness.light,
              surface: Colors.white,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.background,
              foregroundColor: AppColors.navy,
              elevation: 0,
            ),
            cardColor: Colors.white,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: AppColors.darkBackground,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.darkPrimary,
              brightness: Brightness.dark,
              surface: AppColors.darkCard,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.darkBackground,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            cardColor: AppColors.darkCard,
          ),
        ));
  }
}
