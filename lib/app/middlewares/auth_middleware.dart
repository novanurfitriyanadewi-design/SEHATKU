import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';

/// Middleware untuk melindungi route yang membutuhkan login (JWT).
///
/// Jika pengguna belum login mencoba mengakses `/catatan` atau halaman terproteksi
/// lainnya lewat URL atau shortcut, middleware otomatis mengalihkan ke `/login`
/// sebelum halaman sempat dibangun.
class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthController>();
    if (!auth.isLoggedIn.value) {
      return RouteSettings(
        name: AppRoutes.login,
        arguments: route != null ? {'redirectTo': route} : null,
      );
    }
    return null;
  }
}
