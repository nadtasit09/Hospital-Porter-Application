/// บทบาทผู้ใช้ในระบบ มีสองบทบาท
enum UserRole {
  requester,
  porter,
}

/// ข้อความภาษาไทยสำหรับแสดงบทบาทบนหน้าจอ
extension UserRoleLabel on UserRole {
  String get label {
    switch (this) {
      case UserRole.requester:
        return 'ผู้เรียกบริการ';
      case UserRole.porter:
        return 'พนักงานเปล';
    }
  }
}

/// ข้อมูลบัญชีผู้ใช้
///
/// ไม่เก็บรหัสผ่านไว้ในคลาสนี้
class AppUser {
  /// รหัสอ้างอิงภายในระบบ ต้องไม่ซ้ำกัน
  final String id;

  /// รหัสที่ผู้ใช้กรอกตอนเข้าสู่ระบบ
  final String username;

  /// ชื่อที่แสดงบนหน้าจอ
  final String displayName;

  /// สิทธิ์ของบัญชี
  final UserRole role;

  /// รหัสแผนก ใช้เชื่อมกับข้อมูลแผนกภายหลัง
  final String departmentId;

  /// บัญชีนี้เปิดให้ใช้งานหรือไม่
  final bool isActive;

  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.departmentId,
    this.isActive = true,
  });

  /// ใช้ตรวจบทบาทให้อ่านโค้ดง่ายขึ้น
  bool get isRequester => role == UserRole.requester;

  bool get isPorter => role == UserRole.porter;
}