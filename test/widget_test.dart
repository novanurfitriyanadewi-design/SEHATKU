import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sehatku/app/controllers/auth_controller.dart';
import 'package:sehatku/app/routes/app_pages.dart';
import 'package:sehatku/app/routes/app_routes.dart';
import 'package:sehatku/app/services/api_service.dart';

void main() {
  late Map<String, String> secureData;

  setUp(() {
    Get.testMode = true;
    secureData = <String, String>{};
    FlutterSecureStorage.setMockInitialValues(secureData);
  });

  tearDown(() {
    Get.reset();
  });

  Widget buildTestApp({String initialRoute = AppRoutes.login}) {
    return GetMaterialApp(
      initialRoute: initialRoute,
      getPages: AppPages.pages,
    );
  }

  testWidgets('Login form validates email & password before calling server',
      (tester) async {
    var apiCalled = false;
    final client = MockClient((request) async {
      apiCalled = true;
      return http.Response(jsonEncode({'token': 'abc'}), 200);
    });

    final api = ApiService(client: client);
    Get.put(AuthController(apiService: api), permanent: true);

    await tester.pumpWidget(buildTestApp());

    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(apiCalled, isFalse);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'bukan-email',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    expect(apiCalled, isFalse);
  });

  testWidgets(
      'AuthMiddleware blocks unauthenticated /catatan access and redirects to /login',
      (tester) async {
    final client = MockClient((request) async {
      return http.Response('[]', 200);
    });
    Get.put(
      AuthController(apiService: ApiService(client: client)),
      permanent: true,
    );

    await tester.pumpWidget(buildTestApp(initialRoute: AppRoutes.catatan));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.login);
    expect(find.text('Masuk SehatKu'), findsOneWidget);
  });

  testWidgets(
      'Saved JWT in FlutterSecureStorage restores session and allows direct /catatan access',
      (tester) async {
    secureData[ApiService.tokenStorageKey] = 'saved-jwt-999';
    String? receivedAuthHeader;

    final client = MockClient((request) async {
      receivedAuthHeader = request.headers['Authorization'];
      return http.Response('[]', 200);
    });

    final auth = Get.put(
      AuthController(apiService: ApiService(client: client)),
      permanent: true,
    );
    await auth.loadToken();

    expect(auth.isLoggedIn.value, isTrue);

    await tester.pumpWidget(buildTestApp(initialRoute: AppRoutes.catatan));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.catatan);
    expect(receivedAuthHeader, 'Bearer saved-jwt-999');
  });

  testWidgets(
      'Login stores JWT in FlutterSecureStorage and sends Authorization header to /catatan',
      (tester) async {
    String? receivedAuthHeader;

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'token': 'jwt-rahasia-123',
            'user': {'nama': 'Budi', 'email': 'budi@sehatku.id'},
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/catatan')) {
        receivedAuthHeader = request.headers['Authorization'];
        return http.Response(
          jsonEncode([
            {
              'id': '1',
              'title': 'Minum Air 2L',
              'content': 'Target air minum hari ini tercapai.',
            },
          ]),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final auth = Get.put(
      AuthController(apiService: ApiService(client: client)),
      permanent: true,
    );

    await tester.pumpWidget(buildTestApp());

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'budi@sehatku.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(secureData[ApiService.tokenStorageKey], 'jwt-rahasia-123');
    expect(auth.isLoggedIn.value, isTrue);
    expect(Get.currentRoute, AppRoutes.catatan);
    expect(receivedAuthHeader, 'Bearer jwt-rahasia-123');
    expect(find.text('Minum Air 2L'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();

    expect(secureData.containsKey(ApiService.tokenStorageKey), isFalse);
    expect(auth.isLoggedIn.value, isFalse);
    expect(Get.currentRoute, AppRoutes.login);
  });

  testWidgets('Register form validates all fields before calling server',
      (tester) async {
    var registerCalled = false;
    final client = MockClient((request) async {
      registerCalled = true;
      return http.Response(jsonEncode({'message': 'ok'}), 201);
    });

    Get.put(
      AuthController(apiService: ApiService(client: client)),
      permanent: true,
    );

    await tester.pumpWidget(buildTestApp(initialRoute: AppRoutes.register));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Lengkap'),
      'Siti',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'siti@sehatku.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password'),
      'berbeda123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pump();

    expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
    expect(registerCalled, isFalse);
  });
}
