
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

  // Inisialisasi Firebase
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // Inisialisasi GetStorage
  await GetStorage.init();

  // Inisialisasi Auth Controller
  final authController = Get.put(AuthController(), permanent: true);
  await authController.loadToken();

  // Inisialisasi Theme Controller
  final themeController = Get.put(ThemeController(), permanent: true);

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
    return Obx(
          () => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SehatKu',
        initialRoute: initialRoute,
        getPages: AppPages.pages,

        // Pengaturan tema global
        themeMode: themeController.isDark.value
            ? ThemeMode.dark
            : ThemeMode.light,

        // LIGHT THEME
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          scaffoldBackgroundColor: AppColors.background,

          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.light,
            surface: Colors.white,
            onSurface: AppColors.navy,
          ),

          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.navy,
            elevation: 0,
          ),

          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          dialogTheme: DialogThemeData(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),

          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.white,
          ),
        ),

        // DARK THEME
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.darkBackground,

          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.darkPrimary,
            brightness: Brightness.dark,
            surface: AppColors.darkCard,
            onSurface: AppColors.darkText,
          ),

          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.darkBackground,
            foregroundColor: AppColors.darkText,
            elevation: 0,
          ),

          cardTheme: CardThemeData(
            color: AppColors.darkCard,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          dialogTheme: DialogThemeData(
            backgroundColor: AppColors.darkCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),

          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: AppColors.darkCard,
          ),
        ),
      ),
    );
  }
}
