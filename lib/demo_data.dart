import 'app_models.dart';

/// ข้อมูลสำหรับระบบตัวอย่าง
///
/// ชื่อหน่วยงานการพยาบาลอ้างอิงเว็บไซต์ทางการของ
/// โรงพยาบาลมะเร็งลำปาง
///
/// รหัสหน่วยงาน บัญชี ชื่อผู้ใช้ และรหัสผ่าน
/// เป็นข้อมูลสมมติสำหรับการศึกษา
class DemoData {
  DemoData._();

  static const String demoPassword = 'Demo1234';

  /// ชื่อหน่วยงานตามที่พบเผยแพร่
  ///
  /// DEPT003 เป็นรายการชั่วคราวสำหรับบัญชีเปล
  /// ยังไม่ยืนยันชื่อหน่วยงานต้นสังกัด
  static const Map<String, String> departments = {
    'DEPT001': 'งานพยาบาลผู้ป่วยนอก',
    'DEPT002': 'งานพยาบาลหอผู้ป่วยหญิง',

    'DEPT003': 'หน่วยงานพนักงานเปล (รอยืนยันสังกัด)',

    'DEPT004': 'งานพยาบาลผู้ป่วยเวชศาสตร์นิวเคลียร์',
    'DEPT005': 'งานการพยาบาลผู้ป่วยรังสีรักษา',
    'DEPT006': 'งานการพยาบาลผู้ป่วยเคมีบำบัด',
    'DEPT007': 'งานพยาบาลหอผู้ป่วยชาย',
    'DEPT008': 'งานพยาบาลผู้ป่วยผ่าตัด',
    'DEPT009': 'งานพยาบาลผู้ป่วยวิสัญญี',
    'DEPT010': 'งานพยาบาลผู้ป่วยหนักและห้องแยก',
  };

  /// บัญชีสมมติ ไม่ใช่รายชื่อบุคลากรจริง
  static const List<AppUser> users = [
    AppUser(
      id: 'USER001',
      username: 'REQ001',
      displayName: 'ผู้ขอรับบริการทดสอบ 01',
      role: UserRole.requester,
      departmentId: 'DEPT001',
    ),
    AppUser(
      id: 'USER002',
      username: 'REQ002',
      displayName: 'ผู้ขอรับบริการทดสอบ 02',
      role: UserRole.requester,
      departmentId: 'DEPT002',
    ),
    AppUser(
      id: 'USER003',
      username: 'PTR001',
      displayName: 'พนักงานเปลทดสอบ 01',
      role: UserRole.porter,
      departmentId: 'DEPT003',
    ),
    AppUser(
      id: 'USER004',
      username: 'PTR002',
      displayName: 'พนักงานเปลทดสอบ 02',
      role: UserRole.porter,
      departmentId: 'DEPT003',
    ),
  ];

  static AppUser? findUser(String username) {
    final normalizedUsername = username.trim().toUpperCase();

    for (final user in users) {
      if (user.username == normalizedUsername) {
        return user;
      }
    }

    return null;
  }

  static String departmentName(String departmentId) {
    return departments[departmentId] ?? 'ไม่พบข้อมูลหน่วยงาน';
  }
}