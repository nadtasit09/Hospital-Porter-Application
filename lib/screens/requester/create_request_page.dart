import 'package:flutter/material.dart';

class CreateRequestPage extends StatefulWidget {
  const CreateRequestPage({super.key});

  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _departmentController = TextEditingController();
  final _patientDetailsController = TextEditingController();

  String? _transportType;
  bool _needsOxygen = false;

  @override
  void dispose() {
    _departmentController.dispose();
    _patientDetailsController.dispose();
    super.dispose();
  }

  void _previewRequest() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final department = _departmentController.text.trim();
    final patientDetails = _patientDetailsController.text.trim();
    final oxygenText = _needsOxygen ? 'ต้องการ' : 'ไม่ต้องการ';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('ตรวจสอบข้อมูล'),
          content: SingleChildScrollView(
            child: Text(
              'แผนกผู้เรียก: $department\n'
              'การเคลื่อนย้าย: $_transportType\n'
              'ออกซิเจน: $oxygenText\n'
              'ลักษณะผู้ป่วย: $patientDetails\n\n'
              'ขั้นตอนนี้เป็นการแสดงตัวอย่าง ยังไม่ได้ส่งคำขอ',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('กลับไปแก้ไข'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ส่งคำขอ'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'ข้อมูลการเคลื่อนย้าย',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            // ช่องกรอกแผนกผู้เรียก
            TextFormField(
              controller: _departmentController,
              decoration: const InputDecoration(
                labelText: 'แผนกผู้เรียก',
                hintText: 'กรอกชื่อแผนกสำหรับทดสอบ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'กรุณาระบุแผนกผู้เรียก';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ช่องเลือกอุปกรณ์เคลื่อนย้าย
            DropdownButtonFormField<String>(
              initialValue: _transportType,
              decoration: const InputDecoration(
                labelText: 'อุปกรณ์เคลื่อนย้าย',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'รถเข็นนั่ง',
                  child: Text('รถเข็นนั่ง'),
                ),
                DropdownMenuItem(
                  value: 'รถเข็นนอน',
                  child: Text('รถเข็นนอน'),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _transportType = value;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'กรุณาเลือกอุปกรณ์เคลื่อนย้าย';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // เลือกออกซิเจนเพิ่มจากรถเข็นได้
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ต้องการอุปกรณ์ออกซิเจน'),
              controlAffinity: ListTileControlAffinity.leading,
              value: _needsOxygen,
              onChanged: (value) {
                setState(() {
                  _needsOxygen = value ?? false;
                });
              },
            ),
            const SizedBox(height: 12),

            // ช่องกรอกลักษณะผู้ป่วย
            TextFormField(
              controller: _patientDetailsController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'ลักษณะผู้ป่วย',
                hintText: 'ใช้ข้อมูลสมมติสำหรับทดสอบ',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'กรุณาระบุลักษณะผู้ป่วย';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // ตรวจข้อมูลก่อนแสดงกล่องสรุป
            FilledButton(
              onPressed: _previewRequest,
              child: const Text('ตรวจสอบข้อมูล'),
            ),
          ],
        ),
      ),
    );
  }
}