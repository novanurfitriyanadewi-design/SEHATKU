import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';

export 'auth_middleware.dart';

/// Batasi halaman berdasarkan role. Pasang SETELAH AuthMiddleware:
///   middlewares: [AuthMiddleware(), RoleMiddleware('admin')]
class RoleMiddleware extends GetMiddleware {
  final String requiredRole;
  RoleMiddleware(this.requiredRole);

  @override
  int? get priority => 2;

  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthController>();

    debugPrint(
      'DEBUG RoleMiddleware: Target route: "$route", Required role: "$requiredRole", User role: "${auth.role.value}", Status: "${auth.status.value}"',
    );

    if (!auth.isLoggedIn.value) {
      debugPrint('DEBUG RoleMiddleware: User not logged in -> Redirecting to ${AppRoutes.login}');
      return const RouteSettings(name: AppRoutes.login);
    }

    // Pengecekan role tidak sesuai
    if (auth.role.value != requiredRole) {
      final target = auth.homeRoute;
      debugPrint('DEBUG RoleMiddleware: Role mismatch (Required: "$requiredRole", Current: "${auth.role.value}") -> Redirecting to "$target"');
      if (target == route) return null; // Mencegah loop jika sudah berada di halaman tujuan
      return RouteSettings(name: target);
    }

    // Khusus Dokter
    if (requiredRole == 'dokter') {
      if (auth.status.value == 'pending' && route != AppRoutes.dokterPending) {
        debugPrint('DEBUG RoleMiddleware: Dokter status is pending -> Redirecting to ${AppRoutes.dokterPending}');
        return const RouteSettings(name: AppRoutes.dokterPending);
      }
      if (auth.status.value == 'rejected') {
        debugPrint('DEBUG RoleMiddleware: Dokter status is rejected -> Redirecting to ${AppRoutes.login}');
        return const RouteSettings(name: AppRoutes.login);
      }
    }

    debugPrint('DEBUG RoleMiddleware: Access GRANTED for route "$route"');
    return null;
  }
}
