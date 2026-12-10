import 'package:flutter/material.dart';

import 'app_models.dart';
import 'auth_service.dart';
import 'demo_data.dart';
import 'porter_home_page.dart';
import 'requester_home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _hidePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearError(String _) {
    if (_errorMessage == null) return;

    setState(() {
      _errorMessage = null;
    });
  }

  void _fillDemoAccount(String username) {
    _usernameController.text = username;
    _passwordController.text = DemoData.demoPassword;

    setState(() {
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final user = await AuthService.instance.signIn(
        username: _usernameController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      final Widget homePage;

      switch (user.role) {
        case UserRole.requester:
          homePage = RequesterHomePage(user: user);
          break;
        case UserRole.porter:
          homePage = PorterHomePage(user: user);
          break;
      }

      _passwordController.clear();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => homePage,
        ),
        (route) => false,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'เข้าสู่ระบบไม่สำเร็จ กรุณาลองอีกครั้ง';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('บริการเปล'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final largeText =
                MediaQuery.textScalerOf(context).scale(1) > 1.3;

            final wideLayout =
                constraints.maxWidth >= 960 && !largeText;

            return SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: constraints.maxWidth < 600 ? 20 : 40,
                vertical: wideLayout ? 40 : 16,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - value)),
                          child: child,
                        ),
                      );
                    },
                    child: wideLayout
                        ? Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 32,
                                    right: 48,
                                  ),
                                  child: _buildIntroduction(true),
                                ),
                              ),
                              Expanded(
                                child: _buildLoginForm(),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              _buildIntroduction(false),
                              const SizedBox(height: 28),
                              _buildLoginForm(),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIntroduction(bool wideLayout) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.route_rounded,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'โรงพยาบาลมะเร็งลำปาง',
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
        SizedBox(height: wideLayout ? 40 : 24),
        Text(
          'ทุกการเคลื่อนย้าย\nเริ่มจากการประสานงานที่ดี',
          style: wideLayout
              ? theme.textTheme.headlineLarge
              : theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Text(
          'เรียกบริการ รับงาน และติดตามคำขอ\n'
          'ในพื้นที่ทำงานเดียวกัน',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        if (wideLayout) ...[
          const SizedBox(height: 36),
          _introStep('01', 'สร้างคำขอ', 'ระบุสถานที่และอุปกรณ์'),
          _introStep('02', 'รับงาน', 'ตรวจรายละเอียดก่อนปฏิบัติงาน'),
          _introStep('03', 'ติดตาม', 'ดูสถานะและผู้รับผิดชอบ'),
        ],
      ],
    );
  }

  Widget _introStep(
    String number,
    String title,
    String description,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              number,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // ใช้ Material เป็นพื้นของฟอร์มโดยตรง
    // เพื่อให้ ExpansionTile และเอฟเฟกต์การกดวาดได้ถูกต้อง
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'เข้าสู่พื้นที่ทำงาน',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'ระบบจะแสดงหน้าที่ตรงกับบทบาทของบัญชี',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 28),

                TextFormField(
                  controller: _usernameController,
                  enabled: !_isSubmitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: _clearError,
                  decoration: const InputDecoration(
                    labelText: 'รหัสผู้ใช้',
                    hintText: 'เช่น REQ001',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'กรุณากรอกรหัสผู้ใช้';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                TextFormField(
                  controller: _passwordController,
                  enabled: !_isSubmitting,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: _clearError,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'รหัสผ่าน',
                    hintText: 'กรอกรหัสผ่าน',
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                    ),
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'แสดงรหัสผ่าน'
                          : 'ซ่อนรหัสผ่าน',
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _hidePassword = !_hidePassword;
                              });
                            },
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'กรุณากรอกรหัสผ่าน';
                    }
                    return null;
                  },
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: Text(
                      _isSubmitting
                          ? 'กำลังเข้าสู่ระบบ…'
                          : 'เข้าสู่ระบบ',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Theme(
                  data: theme.copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding:
                        const EdgeInsets.only(bottom: 12),
                    title: Text(
                      'บัญชีสำหรับทดลอง',
                      style: theme.textTheme.bodyMedium,
                    ),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _demoButton('REQ001', 'ผู้เรียก 1'),
                            _demoButton('REQ002', 'ผู้เรียก 2'),
                            _demoButton('PTR001', 'พนักงานเปล 1'),
                            _demoButton('PTR002', 'พนักงานเปล 2'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'แตะบัญชีเพื่อกรอกข้อมูลทดลอง\n'
                          'รหัสผ่าน: ${DemoData.demoPassword}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ระบบจำลองเพื่อการศึกษา • ใช้ข้อมูลสมมติ',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _demoButton(String username, String label) {
    return TextButton(
      onPressed: _isSubmitting
          ? null
          : () {
              _fillDemoAccount(username);
            },
      child: Text(label),
    );
  }
}