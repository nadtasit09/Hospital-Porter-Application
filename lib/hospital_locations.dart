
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

  String get displayLabel {
    return '$buildingName • $floorName • $servicePointName';
  }
}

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

  // ======================================
  // จุดรับผู้ป่วย — จำกัดตามหน่วยงาน
  // ======================================

  static List<HospitalLocation> forDepartment(
    String departmentId,
  ) {
    return List<HospitalLocation>.unmodifiable(
      locations.where(
        (location) =>
            location.departmentId == departmentId,
      ),
    );
  }

  static Map<String, String> buildingsForDepartment(
    String departmentId,
  ) {
    final result = <String, String>{};

    for (final location in forDepartment(departmentId)) {
      result[location.buildingId] =
          location.buildingName;
    }

    return Map<String, String>.unmodifiable(result);
  }

  static Map<String, String> floorsForBuilding({
    required String departmentId,
    required String buildingId,
  }) {
    final result = <String, String>{};

    for (final location in forDepartment(departmentId)) {
      if (location.buildingId == buildingId) {
        result[location.floorId] =
            location.floorName;
      }
    }

    return Map<String, String>.unmodifiable(result);
  }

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

  // ======================================
  // จุดหมายปลายทาง — เลือกข้ามหน่วยงานได้
  // ======================================

  /// สถานที่ปลายทางทั้งหมด
  /// ไม่รวมจุดรับต้นทางและจุดพักอุปกรณ์เปล
  static List<HospitalLocation> destinationLocations({
    String? excludeLocationId,
  }) {
    return List<HospitalLocation>.unmodifiable(
      locations.where(
        (location) =>
            location.id != excludeLocationId &&
            location.id != 'LOC008',
      ),
    );
  }

  /// อาคารทั้งหมดที่สามารถส่งผู้ป่วยไปได้
  static Map<String, String> destinationBuildings({
    String? excludeLocationId,
  }) {
    final result = <String, String>{};

    for (final location in destinationLocations(
      excludeLocationId: excludeLocationId,
    )) {
      result[location.buildingId] =
          location.buildingName;
    }

    return Map<String, String>.unmodifiable(result);
  }

  /// ชั้นของอาคารปลายทาง
  static Map<String, String> destinationFloors({
    required String buildingId,
    String? excludeLocationId,
  }) {
    final result = <String, String>{};

    for (final location in destinationLocations(
      excludeLocationId: excludeLocationId,
    )) {
      if (location.buildingId == buildingId) {
        result[location.floorId] =
            location.floorName;
      }
    }

    return Map<String, String>.unmodifiable(result);
  }

  /// จุดบริการปลายทางตามอาคารและชั้น
  static List<HospitalLocation> destinationPoints({
    required String buildingId,
    required String floorId,
    String? excludeLocationId,
  }) {
    return List<HospitalLocation>.unmodifiable(
      destinationLocations(
        excludeLocationId: excludeLocationId,
      ).where(
        (location) =>
            location.buildingId == buildingId &&
            location.floorId == floorId,
      ),
    );
  }

  /// ตรวจสอบว่าปลายทางสามารถใช้งานได้
  static bool isValidDestination({
    required String pickupLocationId,
    required String destinationLocationId,
  }) {
    if (findById(pickupLocationId) == null) {
      return false;
    }

    return destinationLocations(
      excludeLocationId: pickupLocationId,
    ).any(
      (location) =>
          location.id == destinationLocationId,
    );
  }

  // ======================================
  // ค้นหาสถานที่จากรหัส
  // ======================================

  static HospitalLocation? findById(String id) {
    for (final location in locations) {
      if (location.id == id) {
        return location;
      }
    }

    return null;
  }
}
