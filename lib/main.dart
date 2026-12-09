import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'app/controllers/auth_controller.dart';
import 'app/controllers/theme_controller.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    // Chrome: wajib pakai options dari Web app Firebase
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBg2f-YAj89dnIsgEIGWw_b54ZNSoWXtHA",
        authDomain: "sehatku-a34b0.firebaseapp.com",
        projectId: "sehatku-a34b0",
        storageBucket: "sehatku-a34b0.firebasestorage.app",
        messagingSenderId: "440550097666",
        appId: "1:440550097666:web:fe82707a89e0d64e48f81b",
      ),
    );
  } else {
    // Android: otomatis dari google-services.json
    await Firebase.initializeApp();
  }

  await GetStorage.init();
  Get.put(AuthController(), permanent: true);
  final themeController = Get.put(ThemeController());
  runApp(SehatKuApp(themeController: themeController));
}

class SehatKuApp extends StatelessWidget {
  final ThemeController themeController;
  const SehatKuApp({super.key, required this.themeController});

  @override
  Widget build(BuildContext context) {
    return Obx(() => GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SehatKu',
      initialRoute: AppRoutes.login, // sementara untuk tes, nanti balik ke welcome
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