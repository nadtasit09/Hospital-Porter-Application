/// จุดบริการหนึ่งจุดภายในโรงพยาบาลจำลอง
class HospitalLocation {
  final String id;
  final String departmentId;

  final String buildingId;
  final String buildingName;

  final String floorId;
  final String floorName;

  final String servicePointName;

  const HospitalLocation({
    required this.id,
    required this.departmentId,
    required this.buildingId,
    required this.buildingName,
    required this.floorId,
    required this.floorName,
    required this.servicePointName,
  });

  /// ข้อความสำหรับแสดงสถานที่บนหน้าจอ
  String get displayLabel {
    return '$buildingName • $floorName • $servicePointName';
  }
}

/// ข้อมูลสถานที่สมมติ
///
/// departmentId ต้องตรงกับรหัสแผนกใน demo_data.dart
class HospitalLocations {
  HospitalLocations._();

  static const List<HospitalLocation> locations = [
    // แผนกผู้ป่วยนอกจำลอง
    HospitalLocation(
      id: 'LOC001',
      departmentId: 'DEPT001',
      buildingId: 'BLD001',
      buildingName: 'อาคารจำลอง A',
      floorId: 'BLD001-F01',
      floorName: 'ชั้น 1',
      servicePointName: 'จุดบริการผู้ป่วยนอก 01',
    ),
    HospitalLocation(
      id: 'LOC002',
      departmentId: 'DEPT001',
      buildingId: 'BLD001',
      buildingName: 'อาคารจำลอง A',
      floorId: 'BLD001-F01',
      floorName: 'ชั้น 1',
      servicePointName: 'จุดบริการผู้ป่วยนอก 02',
    ),
    HospitalLocation(
      id: 'LOC003',
      departmentId: 'DEPT001',
      buildingId: 'BLD001',
      buildingName: 'อาคารจำลอง A',
      floorId: 'BLD001-F02',
      floorName: 'ชั้น 2',
      servicePointName: 'จุดบริการผู้ป่วยนอก 03',
    ),
    HospitalLocation(
      id: 'LOC004',
      departmentId: 'DEPT001',
      buildingId: 'BLD002',
      buildingName: 'อาคารจำลอง B',
      floorId: 'BLD002-F01',
      floorName: 'ชั้น 1',
      servicePointName: 'จุดบริการผู้ป่วยนอก 04',
    ),

    // หอผู้ป่วยจำลอง
    HospitalLocation(
      id: 'LOC005',
      departmentId: 'DEPT002',
      buildingId: 'BLD002',
      buildingName: 'อาคารจำลอง B',
      floorId: 'BLD002-F02',
      floorName: 'ชั้น 2',
      servicePointName: 'จุดรับผู้ป่วยห้อง 201',
    ),
    HospitalLocation(
      id: 'LOC006',
      departmentId: 'DEPT002',
      buildingId: 'BLD002',
      buildingName: 'อาคารจำลอง B',
      floorId: 'BLD002-F02',
      floorName: 'ชั้น 2',
      servicePointName: 'จุดรับผู้ป่วยห้อง 202',
    ),
    HospitalLocation(
      id: 'LOC007',
      departmentId: 'DEPT002',
      buildingId: 'BLD002',
      buildingName: 'อาคารจำลอง B',
      floorId: 'BLD002-F03',
      floorName: 'ชั้น 3',
      servicePointName: 'จุดรับผู้ป่วยห้อง 301',
    ),

    // หน่วยบริการเปลจำลอง
    HospitalLocation(
      id: 'LOC008',
      departmentId: 'DEPT003',
      buildingId: 'BLD001',
      buildingName: 'อาคารจำลอง A',
      floorId: 'BLD001-F01',
      floorName: 'ชั้น 1',
      servicePointName: 'จุดพักอุปกรณ์เปล',
    ),
  ];

  /// จุดบริการทั้งหมดของแผนก
  static List<HospitalLocation> forDepartment(
    String departmentId,
  ) {
    return List<HospitalLocation>.unmodifiable(
      locations.where(
        (location) => location.departmentId == departmentId,
      ),
    );
  }

  /// อาคารที่มีจุดบริการของแผนกนี้
  ///
  /// คืนค่าเป็น รหัสอาคาร → ชื่ออาคาร
  static Map<String, String> buildingsForDepartment(
    String departmentId,
  ) {
    final result = <String, String>{};

    for (final location in forDepartment(departmentId)) {
      result[location.buildingId] = location.buildingName;
    }

    return Map<String, String>.unmodifiable(result);
  }

  /// ชั้นที่มีจุดบริการของแผนกนี้ในอาคารที่เลือก
  ///
  /// คืนค่าเป็น รหัสชั้น → ชื่อชั้น
  static Map<String, String> floorsForBuilding({
    required String departmentId,
    required String buildingId,
  }) {
    final result = <String, String>{};

    for (final location in forDepartment(departmentId)) {
      if (location.buildingId == buildingId) {
        result[location.floorId] = location.floorName;
      }
    }

    return Map<String, String>.unmodifiable(result);
  }

  /// จุดบริการตามแผนก อาคาร และชั้น
  static List<HospitalLocation> pointsForFloor({
    required String departmentId,
    required String buildingId,
    required String floorId,
  }) {
    return List<HospitalLocation>.unmodifiable(
      locations.where(
        (location) =>
            location.departmentId == departmentId &&
            location.buildingId == buildingId &&
            location.floorId == floorId,
      ),
    );
  }

  /// ค้นหาจุดบริการจากรหัส
  static HospitalLocation? findById(String id) {
    for (final location in locations) {
      if (location.id == id) {
        return location;
      }
    }

    return null;
  }
}