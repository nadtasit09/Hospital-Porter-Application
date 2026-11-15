import 'package:flutter/material.dart';

class PorterHomePage extends StatelessWidget {
  const PorterHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('พนักงานเปล'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text('รายการคำขอที่รอรับงาน'),
      ),
    );
  }
}