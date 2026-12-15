import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ThemeController extends GetxController {
  static const _key = 'isDark';
  static ThemeController get to => Get.find<ThemeController>();

  final _box = GetStorage();
  final isDark = false.obs;

  ThemeMode get mode => isDark.value ? ThemeMode.dark : ThemeMode.light;

  @override
  void onInit() {
    super.onInit();
    isDark.value = _box.read<bool>(_key) ?? false;
  }

  void setDark(bool v) {
    isDark.value = v;
    _box.write(_key, v);
    Get.changeThemeMode(mode);
  }
}