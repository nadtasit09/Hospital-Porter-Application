
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'login_page.dart';

/// แถบด้านบนที่ใช้ร่วมกัน
///
/// แสดงย้อนกลับเมื่อมีหน้าก่อนหน้า
/// แสดงออกจากระบบเมื่อมีบัญชีเข้าสู่ระบบอยู่
class PorterAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final PreferredSizeWidget? bottom;

  const PorterAppBar({
    super.key,
    required this.title,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('ออกจากระบบ?'),
          content: const Text(
            'คุณจะกลับไปหน้าเข้าสู่ระบบ '
            'ข้อมูลในแบบฟอร์มที่ยังไม่ได้บันทึกจะไม่ถูกเก็บ',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('อยู่หน้านี้'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('ออกจากระบบ'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      // ออกจากระบบ Firebase Authentication
      await AuthService.instance.signOut();

      // ตรวจสอบว่าหน้าจอยังทำงานอยู่
      if (!context.mounted) return;

      // ล้างประวัติหน้าที่เคยเปิด
      // เพื่อไม่ให้ย้อนกลับเข้าหน้าบัญชีเดิม
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LoginPage(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'ออกจากระบบไม่สำเร็จ กรุณาลองอีกครั้ง',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = Navigator.of(context).canPop();
    final isLoggedIn = AuthService.instance.isLoggedIn;

    return AppBar(
      automaticallyImplyLeading: false,
      leading: canGoBack
          ? IconButton(
              tooltip: 'ย้อนกลับ',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                Navigator.of(context).maybePop();
              },
            )
          : null,
      title: Text(title),
      actions: [
        if (isLoggedIn)
          IconButton(
            tooltip: 'ออกจากระบบ',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _signOut(context),
          ),
      ],
      bottom: bottom,
    );
  }
}
