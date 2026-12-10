import 'package:flutter/foundation.dart';

import 'app_models.dart';
import 'demo_data.dart';

/// ข้อผิดพลาดที่แสดงให้ผู้ใช้เข้าใจได้
class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

/// จัดการการเข้าสู่ระบบสำหรับระบบจำลอง
///
/// ตรวจบัญชีจาก DemoData เท่านั้น
/// ยังไม่เชื่อมฐานข้อมูลหรือระบบยืนยันตัวตนจริง
class AuthService extends ChangeNotifier {
  AuthService._();

  /// ใช้ตัวจัดการบัญชีชุดเดียวร่วมกันทั้งแอป
  static final AuthService instance = AuthService._();

  AppUser? _currentUser;

  /// ผู้ใช้ที่กำลังเข้าสู่ระบบ
  /// เป็น null เมื่อยังไม่ได้เข้าสู่ระบบ
  AppUser? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  /// ตรวจรหัสผู้ใช้และรหัสผ่านทดลอง
  AppUser signIn({
    required String username,
    required String password,
  }) {
    if (username.trim().isEmpty || password.isEmpty) {
      throw const AuthException(
        'กรุณากรอกรหัสผู้ใช้และรหัสผ่าน',
      );
    }

    final user = DemoData.findUser(username);

    if (user == null || password != DemoData.demoPassword) {
      throw const AuthException(
        'รหัสผู้ใช้หรือรหัสผ่านไม่ถูกต้อง',
      );
    }

    if (!user.isActive) {
      throw const AuthException(
        'บัญชีนี้ถูกระงับการใช้งาน',
      );
    }

    // บันทึกผู้ใช้หลังผ่านการตรวจสอบทุกเงื่อนไขแล้ว
    _currentUser = user;

    // แจ้งส่วนที่ติดตามข้อมูลบัญชีให้ปรับหน้าจอ
    notifyListeners();

    return user;
  }

  /// ออกจากระบบ
  void signOut() {
    if (_currentUser == null) {
      return;
    }

    _currentUser = null;
    notifyListeners();
  }
}