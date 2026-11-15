import 'package:flutter/material.dart';
import 'screens/role_selection_page.dart';

class PorterApp extends StatelessWidget {
  const PorterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ระบบเรียกพนักงานเปล',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),
      home: const RoleSelectionPage(),
    );
  }
}