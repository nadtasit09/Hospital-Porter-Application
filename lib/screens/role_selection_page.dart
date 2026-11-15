import 'package:flutter/material.dart';
import 'requester/create_request_page.dart';
import 'porter/porter_home_page.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ระบบเรียกพนักงานเปล'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'เลือกบทบาทสำหรับทดลองใช้งาน',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_task),
              title: const Text('ผู้เรียก'),
              subtitle: const Text('ส่งคำขอและติดตามสถานะ'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateRequestPage(),
                  ),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.accessible),
              title: const Text('พนักงานเปล'),
              subtitle: const Text('ดูคำขอและรับงาน'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PorterHomePage(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}