
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_models.dart';

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  Future<AppUser> signIn({
    required String username,
    required String password,
  }) async {
    final normalizedUsername =
        username.trim().toUpperCase();

    if (normalizedUsername.isEmpty ||
        password.isEmpty) {
      throw const AuthException(
        'กรุณากรอกรหัสผู้ใช้และรหัสผ่าน',
      );
    }

    final email =
        '${normalizedUsername.toLowerCase()}@example.com';

    try {
      if (kDebugMode) {
        debugPrint('========== LOGIN DEBUG ==========');
        debugPrint('Username: $normalizedUsername');
        debugPrint('Email: $email');
        debugPrint(
          'Auth Project: ${_auth.app.options.projectId}',
        );
        debugPrint(
          'Firestore Project: ${_firestore.app.options.projectId}',
        );
      }

      final credential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      if (kDebugMode) {
        debugPrint('Authentication: SUCCESS');
        debugPrint('UID: $uid');
        debugPrint('Document Path: users/$uid');
      }

      final document = await _firestore
          .collection('Collection ID: users')
          .doc(uid)
          .get(
            const GetOptions(source: Source.server),
          );

      final data = document.data();

      if (kDebugMode) {
        debugPrint('Document Exists: ${document.exists}');
        debugPrint('Document ID: ${document.id}');
        debugPrint('Document Path: ${document.reference.path}');
        debugPrint('Document Fields: ${data?.keys.toList()}');
      }

      if (!document.exists || data == null) {
        throw const AuthException(
          'ไม่พบข้อมูลบัญชีผู้ใช้งาน',
        );
      }

      if (data['isActive'] != true) {
        throw const AuthException(
          'บัญชีนี้ถูกระงับการใช้งาน',
        );
      }

      final UserRole role;

      switch (data['role']) {
        case 'requester':
          role = UserRole.requester;
          break;

        case 'porter':
          role = UserRole.porter;
          break;

        default:
          throw const AuthException(
            'ไม่พบบทบาทผู้ใช้งานที่ถูกต้อง',
          );
      }

      final user = AppUser(
        id: data['id'] as String,
        username: data['username'] as String,
        displayName: data['displayName'] as String,
        role: role,
        departmentId: data['departmentId'] as String,
        isActive: true,
      );

      _currentUser = user;

      notifyListeners();

      if (kDebugMode) {
        debugPrint('User Role: ${user.role.name}');
        debugPrint('Login Result: SUCCESS');
        debugPrint('=================================');
      }

      return user;

    } on FirebaseAuthException catch (error) {
      if (kDebugMode) {
        debugPrint('Firebase Auth Error: ${error.code}');
        debugPrint('Error Message: ${error.message}');
      }

      await signOut();

      switch (error.code) {
        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-email':
          throw const AuthException(
            'รหัสผู้ใช้หรือรหัสผ่านไม่ถูกต้อง',
          );

        case 'user-disabled':
          throw const AuthException(
            'บัญชีนี้ถูกระงับการใช้งาน',
          );

        case 'network-request-failed':
          throw const AuthException(
            'ไม่สามารถเชื่อมต่ออินเทอร์เน็ตได้',
          );

        case 'too-many-requests':
          throw const AuthException(
            'เข้าสู่ระบบบ่อยเกินไป กรุณาลองใหม่ภายหลัง',
          );

        default:
          throw const AuthException(
            'ไม่สามารถเข้าสู่ระบบได้',
          );
      }

    } on FirebaseException catch (error) {
      if (kDebugMode) {
        debugPrint('Firebase Error: ${error.code}');
        debugPrint('Error Message: ${error.message}');
      }

      await signOut();

      if (error.code == 'permission-denied') {
        throw const AuthException(
          'ไม่มีสิทธิ์เข้าถึงข้อมูลบัญชีผู้ใช้งาน',
        );
      }

      if (error.code == 'unavailable') {
        throw const AuthException(
          'ไม่สามารถเชื่อมต่อฐานข้อมูลได้',
        );
      }

      throw const AuthException(
        'ไม่สามารถโหลดข้อมูลผู้ใช้งานได้',
      );

    } on AuthException catch (error) {
      if (kDebugMode) {
        debugPrint('Application Auth Error: ${error.message}');
      }

      await signOut();
      rethrow;

    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Unexpected Error: $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      await signOut();

      throw const AuthException(
        'ไม่สามารถโหลดข้อมูลผู้ใช้งานได้',
      );
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();

    _currentUser = null;

    notifyListeners();

    if (kDebugMode) {
      debugPrint('Firebase Logout: SUCCESS');
    }
  }
}
