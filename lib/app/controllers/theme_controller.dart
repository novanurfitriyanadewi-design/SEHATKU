import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ThemeController extends GetxController {
  final GetStorage _box = GetStorage();
  final RxBool isDark = false.obs;

  @override
  void onInit() {
    super.onInit();
    isDark.value = _box.read('darkMode') ?? false;
  }

  void toggleTheme(bool value) {
    isDark.value = value;
    _box.write('darkMode', value);
    Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
  }
}
