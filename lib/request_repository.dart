
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app_models.dart';
import 'auth_service.dart';
import 'hospital_locations.dart';

enum RequestStatus {
  waiting,
  accepted,
  transporting,
  completed,
  cancelled,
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

  Map<String, dynamic> toMap() => {
    'action': action,
    'actorId': actorId,
    'actorName': actorName,
    'occurredAt': Timestamp.fromDate(occurredAt),
  };

  factory RequestEvent.fromMap(
    Map<String, dynamic> data,
  ) {
    return RequestEvent(
      action: data['action'] as String,
      actorId: data['actorId'] as String,
      actorName: data['actorName'] as String,
      occurredAt:
          (data['occurredAt'] as Timestamp).toDate(),
    );
  }
}

// ==========================================
// โมเดลคำขอ
// ==========================================

class PorterRequest {
  final String id;
  final String requesterId;
  final String requesterName;
  final String departmentId;

  final String pickupLocationId;
  final String pickupLocation;

  final String? destinationLocationId;
  final String? destinationLocation;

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

  // ข้อมูลการยกเลิก
  final DateTime? cancelledAt;
  final String? cancelReason;

  final List<RequestEvent> events;

  const PorterRequest({
    required this.id,
    required this.requesterId,
    required this.requesterName,
    required this.departmentId,
    required this.pickupLocationId,
    required this.pickupLocation,
    this.destinationLocationId,
    this.destinationLocation,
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
    this.cancelledAt,
    this.cancelReason,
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
      case RequestStatus.cancelled:
        return 'ยกเลิกแล้ว';
    }
  }

  bool get isActive =>
      status == RequestStatus.accepted ||
      status == RequestStatus.transporting;

  bool get isCancelled =>
      status == RequestStatus.cancelled;

  bool get isFinished =>
      status == RequestStatus.completed ||
      status == RequestStatus.cancelled;

  bool get canCancel =>
      status == RequestStatus.waiting &&
      porterId == null;

  bool get hasDestination =>
      destinationLocationId != null &&
      destinationLocationId!.trim().isNotEmpty &&
      destinationLocation != null &&
      destinationLocation!.trim().isNotEmpty;

  String get destinationLabel =>
      hasDestination
          ? destinationLocation!
          : 'ไม่ได้ระบุจุดหมายปลายทาง';

  factory PorterRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('ไม่พบข้อมูลคำขอ');
    }

    final rawEvents =
        data['events'] as List<dynamic>? ?? [];

    return PorterRequest(
      id: document.id,
      requesterId: data['requesterId'] as String,
      requesterName: data['requesterName'] as String,
      departmentId: data['departmentId'] as String,
      pickupLocationId:
          data['pickupLocationId'] as String,
      pickupLocation:
          data['pickupLocation'] as String,
      destinationLocationId:
          data['destinationLocationId'] as String?,
      destinationLocation:
          data['destinationLocation'] as String?,
      equipment: data['equipment'] as String,
      needsOxygen: data['needsOxygen'] as bool,
      patientDescription:
          data['patientDescription'] as String,
      createdAt:
          (data['createdAt'] as Timestamp).toDate(),
      status: RequestStatus.values.byName(
        data['status'] as String,
      ),
      porterId: data['porterId'] as String?,
      porterName: data['porterName'] as String?,
      acceptedAt:
          (data['acceptedAt'] as Timestamp?)?.toDate(),
      startedAt:
          (data['startedAt'] as Timestamp?)?.toDate(),
      completedAt:
          (data['completedAt'] as Timestamp?)?.toDate(),
      cancelledAt:
          (data['cancelledAt'] as Timestamp?)?.toDate(),
      cancelReason: data['cancelReason'] as String?,
      events: List<RequestEvent>.unmodifiable(
        rawEvents.map(
          (event) => RequestEvent.fromMap(
            Map<String, dynamic>.from(event as Map),
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'requesterId': requesterId,
      'requesterName': requesterName,
      'departmentId': departmentId,
      'pickupLocationId': pickupLocationId,
      'pickupLocation': pickupLocation,

      if (destinationLocationId != null)
        'destinationLocationId': destinationLocationId,

      if (destinationLocation != null)
        'destinationLocation': destinationLocation,

      'equipment': equipment,
      'needsOxygen': needsOxygen,
      'patientDescription': patientDescription,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status.name,
      'porterId': porterId,
      'porterName': porterName,

      'acceptedAt': acceptedAt == null
          ? null
          : Timestamp.fromDate(acceptedAt!),

      'startedAt': startedAt == null
          ? null
          : Timestamp.fromDate(startedAt!),

      'completedAt': completedAt == null
          ? null
          : Timestamp.fromDate(completedAt!),

      if (cancelledAt != null)
        'cancelledAt': Timestamp.fromDate(cancelledAt!),

      if (cancelReason != null)
        'cancelReason': cancelReason,

      'events': events.map(
        (event) => event.toMap(),
      ).toList(),
    };
  }

  PorterRequest copyWith({
    RequestStatus? status,
    String? porterId,
    String? porterName,
    DateTime? acceptedAt,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    String? cancelReason,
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
      destinationLocationId: destinationLocationId,
      destinationLocation: destinationLocation,
      equipment: equipment,
      needsOxygen: needsOxygen,
      patientDescription: patientDescription,
      createdAt: createdAt,
      status: status ?? this.status,

      porterId: clearAssignment
          ? null
          : porterId ?? this.porterId,

      porterName: clearAssignment
          ? null
          : porterName ?? this.porterName,

      acceptedAt: clearAssignment
          ? null
          : acceptedAt ?? this.acceptedAt,

      startedAt: clearAssignment
          ? null
          : startedAt ?? this.startedAt,

      completedAt: clearAssignment
          ? null
          : completedAt ?? this.completedAt,

      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelReason: cancelReason ?? this.cancelReason,

      events: List<RequestEvent>.unmodifiable(
        events ?? this.events,
      ),
    );
  }
}

// ==========================================
// Firestore Repository
// ==========================================

class RequestRepository extends ChangeNotifier {
  RequestRepository._() {
    AuthService.instance.addListener(_syncFromAuth);
    _syncFromAuth();
  }

  static final RequestRepository instance =
      RequestRepository._();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>>
      get _collection =>
          _firestore.collection('requests');

  CollectionReference<Map<String, dynamic>>
      get _porterStatusCollection =>
          _firestore.collection('porter_status');

  final List<PorterRequest> _requests = [];

  final Map<String, List<PorterRequest>>
      _queryResults = {};

  final List<
      StreamSubscription<
          QuerySnapshot<Map<String, dynamic>>>>
      _subscriptions = [];

  int _generation = 0;
  bool _isLoading = false;
  String? _syncError;

  bool get isLoading => _isLoading;
  String? get syncError => _syncError;

  List<PorterRequest> get requests =>
      List<PorterRequest>.unmodifiable(_requests);

  List<PorterRequest> get waitingRequests {
    final result = _requests.where(
      (request) =>
          request.status == RequestStatus.waiting,
    ).toList();

    result.sort(
      (a, b) => a.createdAt.compareTo(b.createdAt),
    );

    return List.unmodifiable(result);
  }

  List<PorterRequest> requestsFor(String requesterId) {
    return List.unmodifiable(
      _requests.where(
        (request) =>
            request.requesterId == requesterId,
      ),
    );
  }

  List<PorterRequest> jobsForPorter(String porterId) {
    return List.unmodifiable(
      _requests.where(
        (request) =>
            request.porterId == porterId &&
            request.isActive,
      ),
    );
  }

  List<PorterRequest> completedJobsForPorter(
    String porterId,
  ) {
    final jobs = _requests.where(
      (request) =>
          request.porterId == porterId &&
          request.status == RequestStatus.completed,
    ).toList();

    jobs.sort((a, b) {
      return (b.completedAt ?? b.createdAt)
          .compareTo(a.completedAt ?? a.createdAt);
    });

    return List.unmodifiable(jobs);
  }

  // ========================================
  // Real-time Listener
  // ========================================

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }

    _subscriptions.clear();
  }

  void _syncFromAuth() {
    final generation = ++_generation;

    _cancelSubscriptions();
    _requests.clear();
    _queryResults.clear();

    _syncError = null;
    _isLoading = false;

    final currentUser =
        AuthService.instance.currentUser;

    final firebaseUser = _auth.currentUser;

    if (currentUser == null ||
        firebaseUser == null ||
        !currentUser.isActive) {
      notifyListeners();
      return;
    }

    final uid = firebaseUser.uid;

    final queries =
        <String, Query<Map<String, dynamic>>>{};

    if (currentUser.isRequester) {
      queries['requester'] = _collection.where(
        'requesterUid',
        isEqualTo: uid,
      );
    }

    if (currentUser.isPorter) {
      queries['waiting'] = _collection.where(
        'status',
        isEqualTo: RequestStatus.waiting.name,
      );

      queries['assigned'] = _collection.where(
        'porterUid',
        isEqualTo: uid,
      );
    }

    if (queries.isEmpty) {
      notifyListeners();
      return;
    }

    _isLoading = true;

    final readyQueries = <String>{};
    final queryErrors = <String, String>{};

    void updateState() {
      _syncError = queryErrors.isEmpty
          ? null
          : queryErrors.values.join('\n');

      _isLoading =
          readyQueries.length < queries.length;

      _mergeQueryResults();
      notifyListeners();
    }

    for (final entry in queries.entries) {
      final key = entry.key;

      final subscription = entry.value
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snapshot) {
          if (generation != _generation) return;

          if (snapshot.metadata.hasPendingWrites) {
            return;
          }

          if (snapshot.metadata.isFromCache) {
            _queryResults.remove(key);

            queryErrors[key] =
                'ยังไม่ได้รับข้อมูลล่าสุดจากเซิร์ฟเวอร์';

            readyQueries.add(key);
            updateState();
            return;
          }

          try {
            _queryResults[key] = snapshot.docs.map(
              PorterRequest.fromFirestore,
            ).toList();

            readyQueries.add(key);
            queryErrors.remove(key);
            updateState();

          } catch (error) {
            _queryResults.remove(key);
            readyQueries.add(key);

            queryErrors[key] =
                'ไม่สามารถอ่านข้อมูลคำขอได้';

            debugPrint('Firestore Parse Error: $error');

            updateState();
          }
        },
        onError: (Object error) {
          if (generation != _generation) return;

          _queryResults.remove(key);
          readyQueries.add(key);

          queryErrors[key] =
              'ไม่สามารถเชื่อมต่อข้อมูลคำขอได้';

          debugPrint('Firestore Listener Error: $error');

          updateState();
        },
      );

      _subscriptions.add(subscription);
    }

    notifyListeners();
  }

  void _mergeQueryResults() {
    final merged = <String, PorterRequest>{};

    for (final result in _queryResults.values) {
      for (final request in result) {
        merged[request.id] = request;
      }
    }

    _requests
      ..clear()
      ..addAll(merged.values);

    _requests.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );
  }

  // ========================================
  // ตรวจสอบบัญชี
  // ========================================

  AppUser _requireCurrentUser(AppUser user) {
    final current =
        AuthService.instance.currentUser;

    if (current == null ||
        current.id != user.id ||
        !current.isActive ||
        _auth.currentUser == null) {
      throw StateError('กรุณาเข้าสู่ระบบใหม่');
    }

    return current;
  }

  String _requireUid() {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('กรุณาเข้าสู่ระบบใหม่');
    }

    return user.uid;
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

  // ========================================
  // สร้างคำขอใหม่
  // ========================================

  Future<PorterRequest> createRequest({
    required AppUser requester,
    required String pickupLocationId,
    required String destinationLocationId,
    required String equipment,
    required bool needsOxygen,
    required String patientDescription,
  }) async {
    final current = _requireCurrentUser(requester);
    final uid = _requireUid();

    if (!current.isRequester) {
      throw StateError('บัญชีนี้ไม่มีสิทธิ์สร้างคำขอ');
    }

    final pickup = HospitalLocations.findById(
      pickupLocationId,
    );

    if (pickup == null) {
      throw ArgumentError('ไม่พบจุดรับผู้ป่วย');
    }

    if (pickup.departmentId != current.departmentId) {
      throw StateError(
        'จุดรับไม่ตรงกับหน่วยงานของบัญชี',
      );
    }

    final destination = HospitalLocations.findById(
      destinationLocationId,
    );

    if (destination == null ||
        !HospitalLocations.isValidDestination(
          pickupLocationId: pickup.id,
          destinationLocationId: destinationLocationId,
        )) {
      throw ArgumentError(
        'จุดหมายปลายทางไม่ถูกต้อง',
      );
    }

    if (equipment != 'รถเข็นนั่ง' &&
        equipment != 'รถเข็นนอน') {
      throw ArgumentError('ประเภทอุปกรณ์ไม่ถูกต้อง');
    }

    final description = patientDescription.trim();

    if (description.isEmpty ||
        description.length > 300) {
      throw ArgumentError(
        'กรุณาระบุรายละเอียดไม่เกิน 300 ตัวอักษร',
      );
    }

    final now = DateTime.now();
    final requestId = 'PEL-${_collection.doc().id}';

    final request = PorterRequest(
      id: requestId,
      requesterId: current.id,
      requesterName: current.displayName,
      departmentId: current.departmentId,
      pickupLocationId: pickup.id,
      pickupLocation: pickup.displayLabel,
      destinationLocationId: destination.id,
      destinationLocation: destination.displayLabel,
      equipment: equipment,
      needsOxygen: needsOxygen,
      patientDescription: description,
      createdAt: now,
      events: List.unmodifiable([
        _event('สร้างคำขอ', current, now),
      ]),
    );

    await _collection.doc(requestId).set({
      ...request.toMap(),
      'requesterUid': uid,
      'porterUid': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    debugPrint('Create Request: SUCCESS');
    debugPrint('Request ID: $requestId');

    return request;
  }

  // ========================================
  // ยกเลิกคำขอโดยผู้เรียก
  // ========================================

  Future<PorterRequest> cancelRequest({
    required String requestId,
    required AppUser requester,
    required String reason,
  }) async {
    final current = _requireCurrentUser(requester);
    final uid = _requireUid();

    if (!current.isRequester) {
      throw StateError(
        'เฉพาะผู้เรียกเท่านั้นที่ยกเลิกคำขอได้',
      );
    }

    final cleanedReason = reason.trim();

    if (cleanedReason.isEmpty ||
        cleanedReason.length > 300) {
      throw ArgumentError(
        'กรุณาระบุเหตุผลไม่เกิน 300 ตัวอักษร',
      );
    }

    final document = _collection.doc(requestId);

    final updated =
        await _firestore.runTransaction<PorterRequest>(
      (transaction) async {
        final snapshot =
            await transaction.get(document);

        if (!snapshot.exists) {
          throw StateError('ไม่พบคำขอนี้');
        }

        final data = snapshot.data()!;

        final request =
            PorterRequest.fromFirestore(snapshot);

        if (data['requesterUid'] != uid ||
            request.requesterId != current.id) {
          throw StateError(
            'คุณไม่มีสิทธิ์ยกเลิกคำขอนี้',
          );
        }

        if (!request.canCancel ||
            data['porterUid'] != null) {
          throw StateError(
            'ไม่สามารถยกเลิกได้ '
            'เนื่องจากสถานะคำขอเปลี่ยนแปลงแล้ว',
          );
        }

        final now = DateTime.now();

        final event = _event(
          'ยกเลิกคำขอ',
          current,
          now,
        );

        transaction.update(document, {
          'status': RequestStatus.cancelled.name,
          'cancelReason': cleanedReason,
          'cancelledAt': FieldValue.serverTimestamp(),
          'events': FieldValue.arrayUnion([
            event.toMap(),
          ]),
        });

        return request.copyWith(
          status: RequestStatus.cancelled,
          cancelledAt: now,
          cancelReason: cleanedReason,
          events: [
            ...request.events,
            event,
          ],
        );
      },
    );

    debugPrint('Cancel Request: SUCCESS');
    debugPrint('Request ID: $requestId');

    return updated;
  }

  // ========================================
  // รับงาน / เริ่มงาน / จบงาน / คืนงาน
  // ========================================

  Future<PorterRequest> acceptRequest({
    required String requestId,
    required AppUser porter,
  }) {
    return _updateRequest(
      requestId: requestId,
      porter: porter,
      expectedStatus: RequestStatus.waiting,
      nextStatus: RequestStatus.accepted,
      action: 'รับงาน',
    );
  }

  Future<PorterRequest> startRequest({
    required String requestId,
    required AppUser porter,
  }) {
    return _updateRequest(
      requestId: requestId,
      porter: porter,
      expectedStatus: RequestStatus.accepted,
      nextStatus: RequestStatus.transporting,
      action: 'เริ่มเคลื่อนย้าย',
    );
  }

  Future<PorterRequest> completeRequest({
    required String requestId,
    required AppUser porter,
  }) {
    return _updateRequest(
      requestId: requestId,
      porter: porter,
      expectedStatus: RequestStatus.transporting,
      nextStatus: RequestStatus.completed,
      action: 'เสร็จสิ้นงาน',
    );
  }

  Future<PorterRequest> releaseRequest({
    required String requestId,
    required AppUser porter,
    required String reason,
  }) {
    final cleanedReason = reason.trim();

    if (cleanedReason.isEmpty ||
        cleanedReason.length > 300) {
      throw ArgumentError(
        'กรุณาระบุเหตุผลไม่เกิน 300 ตัวอักษร',
      );
    }

    return _updateRequest(
      requestId: requestId,
      porter: porter,
      expectedStatus: RequestStatus.accepted,
      nextStatus: RequestStatus.waiting,
      action: 'คืนงานเข้าคิว — เหตุผล: $cleanedReason',
    );
  }

  int _activeCountDelta(
    RequestStatus previous,
    RequestStatus next,
  ) {
    final wasActive =
        previous == RequestStatus.accepted ||
        previous == RequestStatus.transporting;

    final willBeActive =
        next == RequestStatus.accepted ||
        next == RequestStatus.transporting;

    if (!wasActive && willBeActive) return 1;
    if (wasActive && !willBeActive) return -1;

    return 0;
  }

  // ========================================
  // Transaction ของพนักงานเปล
  // ========================================

  Future<PorterRequest> _updateRequest({
    required String requestId,
    required AppUser porter,
    required RequestStatus expectedStatus,
    required RequestStatus nextStatus,
    required String action,
  }) async {
    final current = _requireCurrentUser(porter);
    final uid = _requireUid();

    if (!current.isPorter) {
      throw StateError(
        'เฉพาะพนักงานเปลเท่านั้นที่ทำรายการนี้ได้',
      );
    }

    final document = _collection.doc(requestId);
    final statusDocument =
        _porterStatusCollection.doc(uid);

    final delta = _activeCountDelta(
      expectedStatus,
      nextStatus,
    );

    final updatedRequest =
        await _firestore.runTransaction<PorterRequest>(
      (transaction) async {
        final snapshot =
            await transaction.get(document);

        if (!snapshot.exists) {
          throw StateError('ไม่พบคำขอนี้');
        }

        final data = snapshot.data()!;

        final request =
            PorterRequest.fromFirestore(snapshot);

        if (request.status != expectedStatus) {
          throw StateError(
            'สถานะงานมีการเปลี่ยนแปลงแล้ว '
            'กรุณาตรวจสอบรายการล่าสุด',
          );
        }

        if (expectedStatus == RequestStatus.waiting) {
          if (data['porterUid'] != null) {
            throw StateError(
              'งานนี้มีผู้รับผิดชอบแล้ว',
            );
          }
        } else {
          if (data['porterUid'] != uid ||
              request.porterId != current.id) {
            throw StateError(
              'คุณไม่ได้เป็นผู้รับผิดชอบงานนี้',
            );
          }
        }

        int? newActiveCount;

        if (delta != 0) {
          final statusSnapshot =
              await transaction.get(statusDocument);

          if (!statusSnapshot.exists) {
            throw StateError(
              'ยังไม่มีข้อมูลสถานะพนักงานเปล',
            );
          }

          final statusData = statusSnapshot.data()!;

          if (statusData['porterId'] != current.id ||
              statusData['isActive'] != true) {
            throw StateError(
              'ข้อมูลบัญชีพนักงานเปลไม่ถูกต้อง',
            );
          }

          final count = statusData['activeCount'];

          if (count is! int || count < 0) {
            throw StateError(
              'จำนวนงานในฐานข้อมูลไม่ถูกต้อง',
            );
          }

          newActiveCount = count + delta;

          if (newActiveCount < 0) {
            throw StateError(
              'จำนวนงานไม่สอดคล้องกัน '
              'กรุณาติดต่อผู้ดูแลระบบ',
            );
          }
        }

        final now = DateTime.now();
        final event = _event(action, current, now);

        final events = [
          ...request.events,
          event,
        ];

        final updates = <String, dynamic>{
          'status': nextStatus.name,
          'events': FieldValue.arrayUnion([
            event.toMap(),
          ]),
        };

        PorterRequest updated;

        switch (nextStatus) {
          case RequestStatus.accepted:
            updates.addAll({
              'porterUid': uid,
              'porterId': current.id,
              'porterName': current.displayName,
              'acceptedAt': FieldValue.serverTimestamp(),
            });

            updated = request.copyWith(
              status: nextStatus,
              porterId: current.id,
              porterName: current.displayName,
              acceptedAt: now,
              events: events,
            );
            break;

          case RequestStatus.transporting:
            updates['startedAt'] =
                FieldValue.serverTimestamp();

            updated = request.copyWith(
              status: nextStatus,
              startedAt: now,
              events: events,
            );
            break;

          case RequestStatus.completed:
            updates['completedAt'] =
                FieldValue.serverTimestamp();

            updated = request.copyWith(
              status: nextStatus,
              completedAt: now,
              events: events,
            );
            break;

          case RequestStatus.waiting:
            updates.addAll({
              'porterUid': null,
              'porterId': null,
              'porterName': null,
              'acceptedAt': null,
              'startedAt': null,
              'completedAt': null,
            });

            updated = request.copyWith(
              status: nextStatus,
              clearAssignment: true,
              events: events,
            );
            break;

          case RequestStatus.cancelled:
            throw StateError(
              'พนักงานเปลไม่มีสิทธิ์ยกเลิกคำขอ',
            );
        }

        transaction.update(document, updates);

        if (newActiveCount != null) {
          transaction.update(statusDocument, {
            'activeCount': newActiveCount,
            'lastRequestId': requestId,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        return updated;
      },
    );

    debugPrint('Request Update: SUCCESS');
    debugPrint('Request ID: $requestId');
    debugPrint('Status: ${nextStatus.name}');

    if (delta != 0) {
      debugPrint('Porter Status Update: SUCCESS');
      debugPrint('Active Count Delta: $delta');
    }

    return updatedRequest;
  }

  @override
  void dispose() {
    _generation++;
    AuthService.instance.removeListener(_syncFromAuth);
    _cancelSubscriptions();
    super.dispose();
  }
}
