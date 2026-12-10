import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hospital_porter_application/app.dart';
import 'package:hospital_porter_application/auth_service.dart';
import 'package:hospital_porter_application/login_page.dart';

void main() {
  setUp(() {
    AuthService.instance.signOut();
  });

  testWidgets(
    'เปิดหน้าล็อกอินและตรวจข้อมูลว่าง',
    (WidgetTester tester) async {
      await tester.pumpWidget(const PorterApp());
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);

      final loginButton = find.widgetWithText(
        FilledButton,
        'เข้าสู่ระบบ',
      );

      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(
        find.text('กรุณากรอกรหัสผู้ใช้'),
        findsOneWidget,
      );

      expect(
        find.text('กรุณากรอกรหัสผ่าน'),
        findsOneWidget,
      );

      expect(
        AuthService.instance.isLoggedIn,
        isFalse,
      );
    },
  );
}