import 'package:flutter/foundation.dart';

import 'app_models.dart';
import 'auth_service.dart';
import 'hospital_locations.dart';

enum RequestStatus {
  waiting,
  accepted,
  transporting,
  completed,
}

class RequestEvent {
  final String action;
  final String actorId;
  final String actorName;
  final DateTime occurredAt;

  const RequestEvent({
    required this.action,
    required this.actorId,
    required this.actorName,
    required this.occurredAt,
  });
}

class PorterRequest {
  final String id;
  final String requesterId;
  final String requesterName;
  final String departmentId;

  /// รหัสจุดบริการสำหรับเชื่อมข้อมูลสถานที่
  final String pickupLocationId;

  /// ข้อความสถานที่ ณ เวลาสร้างคำขอ
  final String pickupLocation;

  final String equipment;
  final bool needsOxygen;
  final String patientDescription;
  final DateTime createdAt;

  final RequestStatus status;
  final String? porterId;
  final String? porterName;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  final List<RequestEvent> events;

  const PorterRequest({
    required this.id,
    required this.requesterId,
    required this.requesterName,
    required this.departmentId,
    required this.pickupLocationId,
    required this.pickupLocation,
    required this.equipment,
    required this.needsOxygen,
    required this.patientDescription,
    required this.createdAt,
    this.status = RequestStatus.waiting,
    this.porterId,
    this.porterName,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.events = const [],
  });

  String get statusLabel {
    switch (status) {
      case RequestStatus.waiting:
        return 'รอรับงาน';
      case RequestStatus.accepted:
        return 'รับงานแล้ว';
      case RequestStatus.transporting:
        return 'กำลังเคลื่อนย้าย';
      case RequestStatus.completed:
        return 'เสร็จสิ้น';
    }
  }

  bool get isActive {
    return status == RequestStatus.accepted ||
        status == RequestStatus.transporting;
  }

  PorterRequest copyWith({
    RequestStatus? status,
    String? porterId,
    String? porterName,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    List<RequestEvent>? events,
    bool clearAssignment = false,
  }) {
    return PorterRequest(
      id: id,
      requesterId: requesterId,
      requesterName: requesterName,
      departmentId: departmentId,
      pickupLocationId: pickupLocationId,
      pickupLocation: pickupLocation,
      equipment: equipment,
      needsOxygen: needsOxygen,
      patientDescription: patientDescription,
      createdAt: createdAt,
      status: status ?? this.status,
      porterId: clearAssignment ? null : porterId ?? this.porterId,
      porterName:
          clearAssignment ? null : porterName ?? this.porterName,
      acceptedAt:
          clearAssignment ? null : acceptedAt ?? this.acceptedAt,
      startedAt:
          clearAssignment ? null : startedAt ?? this.startedAt,
      completedAt:
          clearAssignment ? null : completedAt ?? this.completedAt,
      events: List<RequestEvent>.unmodifiable(
        events ?? this.events,
      ),
    );
  }
}

/// ข้อมูลจำลองในหน่วยความจำ ยังไม่ใช่ฐานข้อมูล
class RequestRepository extends ChangeNotifier {
  RequestRepository._();

  static final RequestRepository instance = RequestRepository._();

  final List<PorterRequest> _requests = [];
  int _nextNumber = 1;

  List<PorterRequest> get requests {
    return List<PorterRequest>.unmodifiable(_requests);
  }

  List<PorterRequest> get waitingRequests {
    return List<PorterRequest>.unmodifiable(
      _requests.where(
        (request) => request.status == RequestStatus.waiting,
      ),
    );
  }

  List<PorterRequest> requestsFor(String requesterId) {
    return List<PorterRequest>.unmodifiable(
      _requests.where(
        (request) => request.requesterId == requesterId,
      ),
    );
  }

  List<PorterRequest> jobsForPorter(String porterId) {
    return List<PorterRequest>.unmodifiable(
      _requests.where(
        (request) =>
            request.porterId == porterId && request.isActive,
      ),
    );
  }

  List<PorterRequest> completedJobsForPorter(String porterId) {
    final jobs = _requests
        .where(
          (request) =>
              request.porterId == porterId &&
              request.status == RequestStatus.completed,
        )
        .toList();

    jobs.sort((first, second) {
      final firstTime = first.completedAt ?? first.createdAt;
      final secondTime = second.completedAt ?? second.createdAt;

      return secondTime.compareTo(firstTime);
    });

    return List<PorterRequest>.unmodifiable(jobs);
  }

  AppUser _requireCurrentUser(AppUser user) {
    final current = AuthService.instance.currentUser;

    if (current == null ||
        current.id != user.id ||
        !current.isActive) {
      throw StateError('กรุณาเข้าสู่ระบบใหม่');
    }

    return current;
  }

  int _findIndex(String requestId) {
    final index = _requests.indexWhere(
      (request) => request.id == requestId,
    );

    if (index == -1) {
      throw StateError('ไม่พบคำขอนี้');
    }

    return index;
  }

  AppUser _requireAssignedPorter(
    AppUser porter,
    PorterRequest request,
  ) {
    final current = _requireCurrentUser(porter);

    if (!current.isPorter || request.porterId != current.id) {
      throw StateError(
        'เฉพาะพนักงานเปลผู้รับผิดชอบเท่านั้นที่ทำรายการนี้ได้',
      );
    }

    return current;
  }

  RequestEvent _event(
    String action,
    AppUser actor,
    DateTime time,
  ) {
    return RequestEvent(
      action: action,
      actorId: actor.id,
      actorName: actor.displayName,
      occurredAt: time,
    );
  }

  PorterRequest _saveUpdate(
    int index,
    PorterRequest request,
  ) {
    _requests[index] = request;
    notifyListeners();
    return request;
  }

  PorterRequest createRequest({
    required AppUser requester,
    required String pickupLocationId,
    required String equipment,
    required bool needsOxygen,
    required String patientDescription,
  }) {
    final current = _requireCurrentUser(requester);

    if (!current.isRequester) {
      throw StateError('บัญชีนี้ไม่มีสิทธิ์สร้างคำขอ');
    }

    final location = HospitalLocations.findById(pickupLocationId);

    if (location == null) {
      throw ArgumentError('ไม่พบจุดบริการที่เลือก');
    }

    if (location.departmentId != current.departmentId) {
      throw StateError('จุดบริการไม่ตรงกับแผนกของบัญชี');
    }

    final description = patientDescription.trim();

    if (description.isEmpty || description.length > 300) {
      throw ArgumentError(
        'กรุณาระบุลักษณะผู้ป่วยไม่เกิน 300 ตัวอักษร',
      );
    }

    if (equipment != 'รถเข็นนั่ง' && equipment != 'รถเข็นนอน') {
      throw ArgumentError('ประเภทอุปกรณ์ไม่ถูกต้อง');
    }

    final now = DateTime.now();

    final request = PorterRequest(
      id: 'PEL-${_nextNumber.toString().padLeft(4, '0')}',
      requesterId: current.id,
      requesterName: current.displayName,
      departmentId: current.departmentId,
      pickupLocationId: location.id,
      pickupLocation: location.displayLabel,
      equipment: equipment,
      needsOxygen: needsOxygen,
      patientDescription: description,
      createdAt: now,
      events: List<RequestEvent>.unmodifiable([
        _event('สร้างคำขอ', current, now),
      ]),
    );

    _nextNumber++;
    _requests.insert(0, request);
    notifyListeners();

    return request;
  }

  PorterRequest acceptRequest({
    required String requestId,
    required AppUser porter,
  }) {
    final current = _requireCurrentUser(porter);

    if (!current.isPorter) {
      throw StateError('เฉพาะพนักงานเปลเท่านั้นที่รับงานได้');
    }

    final index = _findIndex(requestId);
    final request = _requests[index];

    if (request.status != RequestStatus.waiting) {
      throw StateError('งานนี้ไม่อยู่ในสถานะรอรับแล้ว');
    }

    final now = DateTime.now();

    return _saveUpdate(
      index,
      request.copyWith(
        status: RequestStatus.accepted,
        porterId: current.id,
        porterName: current.displayName,
        acceptedAt: now,
        events: [
          ...request.events,
          _event('รับงาน', current, now),
        ],
      ),
    );
  }

  PorterRequest startRequest({
    required String requestId,
    required AppUser porter,
  }) {
    final index = _findIndex(requestId);
    final request = _requests[index];
    final current = _requireAssignedPorter(porter, request);

    if (request.status != RequestStatus.accepted) {
      throw StateError('เริ่มเคลื่อนย้ายได้เฉพาะงานที่รับแล้ว');
    }

    final now = DateTime.now();

    return _saveUpdate(
      index,
      request.copyWith(
        status: RequestStatus.transporting,
        startedAt: now,
        events: [
          ...request.events,
          _event('เริ่มเคลื่อนย้าย', current, now),
        ],
      ),
    );
  }

  PorterRequest completeRequest({
    required String requestId,
    required AppUser porter,
  }) {
    final index = _findIndex(requestId);
    final request = _requests[index];
    final current = _requireAssignedPorter(porter, request);

    if (request.status != RequestStatus.transporting) {
      throw StateError('ต้องเริ่มเคลื่อนย้ายก่อนจบงาน');
    }

    final now = DateTime.now();

    return _saveUpdate(
      index,
      request.copyWith(
        status: RequestStatus.completed,
        completedAt: now,
        events: [
          ...request.events,
          _event('เสร็จสิ้นงาน', current, now),
        ],
      ),
    );
  }

  PorterRequest releaseRequest({
    required String requestId,
    required AppUser porter,
    required String reason,
  }) {
    final index = _findIndex(requestId);
    final request = _requests[index];
    final current = _requireAssignedPorter(porter, request);

    if (request.status != RequestStatus.accepted) {
      throw StateError(
        'คืนงานได้เฉพาะก่อนเริ่มเคลื่อนย้ายเท่านั้น',
      );
    }

    final cleanedReason = reason.trim();

    if (cleanedReason.isEmpty || cleanedReason.length > 300) {
      throw ArgumentError(
        'กรุณาระบุเหตุผลไม่เกิน 300 ตัวอักษร',
      );
    }

    final now = DateTime.now();

    return _saveUpdate(
      index,
      request.copyWith(
        status: RequestStatus.waiting,
        clearAssignment: true,
        events: [
          ...request.events,
          _event(
            'คืนงานเข้าคิว — เหตุผล: $cleanedReason',
            current,
            now,
          ),
        ],
      ),
    );
  }
}