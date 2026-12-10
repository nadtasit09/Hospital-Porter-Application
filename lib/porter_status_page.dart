
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum _PorterFilter {
  all,
  available,
  busy,
  unknown,
}

// ==========================================
// โมเดลสถานะพนักงานเปล
// ==========================================

class PorterStatus {
  final String uid;
  final String porterId;
  final String username;
  final String displayName;
  final bool isActive;
  final int activeCount;
  final DateTime? updatedAt;

  const PorterStatus({
    required this.uid,
    required this.porterId,
    required this.username,
    required this.displayName,
    required this.isActive,
    required this.activeCount,
    this.updatedAt,
  });

  bool get isUnknown => updatedAt == null;

  bool get isBusy =>
      !isUnknown && activeCount > 0;

  bool get isAvailable =>
      !isUnknown && activeCount == 0;

  String get statusLabel {
    if (isUnknown) {
      return 'ยังไม่ทราบสถานะ';
    }

    return isBusy
        ? 'กำลังปฏิบัติหน้าที่'
        : 'ว่าง';
  }

  factory PorterStatus.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'ไม่พบข้อมูลพนักงานเปล',
      );
    }

    final count = data['activeCount'];

    if (count is! int || count < 0) {
      throw StateError(
        'จำนวนงานของพนักงานไม่ถูกต้อง',
      );
    }

    return PorterStatus(
      uid: document.id,

      porterId:
          data['porterId'] as String,

      username:
          data['username'] as String,

      displayName:
          data['displayName'] as String,

      isActive:
          data['isActive'] as bool,

      activeCount: count,

      updatedAt:
          (data['updatedAt'] as Timestamp?)
              ?.toDate(),
    );
  }
}

// ==========================================
// หน้าสถานะพนักงานเปล
// ==========================================

class PorterStatusPage extends StatefulWidget {
  const PorterStatusPage({
    super.key,
  });

  @override
  State<PorterStatusPage> createState() =>
      _PorterStatusPageState();
}

class _PorterStatusPageState
    extends State<PorterStatusPage> {

  _PorterFilter _filter =
      _PorterFilter.all;

  late final Stream<
      QuerySnapshot<Map<String, dynamic>>>
      _statusStream;

  static const _busyColor =
      Color(0xFF146C2E);

  static const _availableColor =
      Color(0xFFB3261E);

  @override
  void initState() {
    super.initState();

    _statusStream = FirebaseFirestore.instance
        .collection('porter_status')
        .snapshots(
          includeMetadataChanges: true,
        );
  }

  // ========================================
  // กรองรายชื่อพนักงาน
  // ========================================

  List<PorterStatus> _filterPorters(
    List<PorterStatus> porters,
  ) {
    switch (_filter) {
      case _PorterFilter.all:
        return porters;

      case _PorterFilter.available:
        return porters
            .where(
              (porter) => porter.isAvailable,
            )
            .toList();

      case _PorterFilter.busy:
        return porters
            .where(
              (porter) => porter.isBusy,
            )
            .toList();

      case _PorterFilter.unknown:
        return porters
            .where(
              (porter) => porter.isUnknown,
            )
            .toList();
    }
  }

  // ========================================
  // หน้าหลัก
  // ========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'สถานะพนักงานเปล',
        ),
      ),

      body: SafeArea(
        child: StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: _statusStream,

          builder: (context, snapshot) {

            if (snapshot.hasError) {
              return _buildMessage(
                icon: Icons.cloud_off_outlined,

                title: 'โหลดข้อมูลไม่สำเร็จ',

                description:
                    'กรุณาตรวจสอบอินเทอร์เน็ต '
                    'และสิทธิ์เข้าถึงฐานข้อมูล',
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final data = snapshot.data!;

            // ไม่ใช้ข้อมูลแคชเป็นสถานะปัจจุบัน

            if (data.metadata.isFromCache ||
                data.metadata.hasPendingWrites) {

              return _buildMessage(
                icon: Icons.sync_rounded,

                title: 'กำลังตรวจสอบข้อมูลล่าสุด',

                description:
                    'ยังไม่ได้รับการยืนยันข้อมูล'
                    'จากเซิร์ฟเวอร์',
              );
            }

            try {
              final porters = data.docs
                  .map(
                    PorterStatus.fromFirestore,
                  )
                  .where(
                    (porter) => porter.isActive,
                  )
                  .toList();

              porters.sort(
                (a, b) =>
                    a.username.compareTo(b.username),
              );

              return _buildContent(porters);

            } catch (error) {
              debugPrint(
                'Porter Status Error: $error',
              );

              return _buildMessage(
                icon: Icons.error_outline,

                title: 'ข้อมูลสถานะไม่ถูกต้อง',

                description:
                    'กรุณาตรวจสอบ Fields '
                    'ใน Collection porter_status',
              );
            }
          },
        ),
      ),
    );
  }

  // ========================================
  // เนื้อหาหลัก
  // ========================================

  Widget _buildContent(
    List<PorterStatus> porters,
  ) {
    final theme = Theme.of(context);

    final available = porters.where(
      (porter) => porter.isAvailable,
    ).length;

    final busy = porters.where(
      (porter) => porter.isBusy,
    ).length;

    final unknown = porters.where(
      (porter) => porter.isUnknown,
    ).length;

    final visible = _filterPorters(porters);

    return LayoutBuilder(
      builder: (context, constraints) {

        final padding =
            constraints.maxWidth < 600
                ? 16.0
                : 28.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),

          child: Align(
            alignment: Alignment.topCenter,

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1200,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                children: [
                  _buildHeader(),

                  const SizedBox(height: 20),

                  _buildSummary(
                    total: porters.length,
                    available: available,
                    busy: busy,
                    unknown: unknown,
                  ),

                  const SizedBox(height: 28),

                  Text(
                    'รายชื่อพนักงานเปล',

                    style:
                        theme.textTheme.titleLarge,
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,

                    children: [
                      _filterChip(
                        'ทั้งหมด',
                        _PorterFilter.all,
                      ),

                      _filterChip(
                        'ว่าง',
                        _PorterFilter.available,
                      ),

                      _filterChip(
                        'กำลังปฏิบัติหน้าที่',
                        _PorterFilter.busy,
                      ),

                      _filterChip(
                        'ไม่ทราบสถานะ',
                        _PorterFilter.unknown,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Text(
                    '${visible.length} คน',

                    style:
                        theme.textTheme.bodyMedium,
                  ),

                  const SizedBox(height: 12),

                  if (visible.isEmpty)
                    _buildEmptyState()

                  else
                    LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final largeText =
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(1) > 1.3;

                        final columns =
                            constraints.maxWidth >=
                                    800 &&
                                !largeText
                                ? 2
                                : 1;

                        final width =
                            (constraints.maxWidth -
                                    (columns - 1) *
                                        16) /
                                columns;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,

                          children: visible.map(
                            (porter) {
                              return SizedBox(
                                key: ValueKey(
                                  porter.uid,
                                ),

                                width: width,

                                child:
                                    _buildPorterCard(
                                  porter,
                                ),
                              );
                            },
                          ).toList(),
                        );
                      },
                    ),

                  const SizedBox(height: 24),

                  Text(
                    'สถานะอ้างอิงจากจำนวนงานที่รับผิดชอบ '
                    'ไม่ใช่สถานะออนไลน์หรือการเข้างาน',

                    textAlign: TextAlign.center,

                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ========================================
  // Header
  // ========================================

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: colors.primaryContainer,

        borderRadius:
            BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.groups_outlined,

            size: 40,

            color: colors.primary,
          ),

          const SizedBox(height: 16),

          Text(
            'สถานะหน่วยบริการเปล',

            style: theme.textTheme.headlineSmall,
          ),

          const SizedBox(height: 8),

          Text(
            'ตรวจสอบสถานะและจำนวนงาน'
            'ของพนักงานเปล',

            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Icon(
                Icons.cloud_done_outlined,

                size: 20,

                color: colors.primary,
              ),

              const SizedBox(width: 8),

              const Expanded(
                child: Text(
                  'รับข้อมูลจาก Firestore แบบ Real-time',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========================================
  // สรุปจำนวนพนักงาน
  // ========================================

  Widget _buildSummary({
    required int total,
    required int available,
    required int busy,
    required int unknown,
  }) {
    final colors =
        Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {

        final largeText =
            MediaQuery.textScalerOf(context)
                    .scale(1) >
                1.3;

        final columns = largeText ||
                constraints.maxWidth < 340

            ? 1

            : constraints.maxWidth >= 760

                ? 4

                : 2;

        final width =
            (constraints.maxWidth -
                    (columns - 1) * 12) /
                columns;

        final cards = [
          _summaryCard(
            label: 'พนักงานทั้งหมด',

            count: total,

            icon: Icons.groups_outlined,

            color: colors.primary,
          ),

          _summaryCard(
            label: 'ว่าง',

            count: available,

            icon: Icons.person_outline,

            color: _availableColor,
          ),

          _summaryCard(
            label: 'กำลังปฏิบัติหน้าที่',

            count: busy,

            icon: Icons.assignment_outlined,

            color: _busyColor,
          ),

          _summaryCard(
            label: 'ไม่ทราบสถานะ',

            count: unknown,

            icon: Icons.help_outline,

            color: colors.onSurfaceVariant,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,

          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: card,
              ),
          ],
        );
      },
    );
  }

  Widget _summaryCard({
    required String label,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),

      decoration: _cardDecoration(),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            icon,

            size: 28,

            color: color,
          ),

          const SizedBox(height: 12),

          Text(
            '$count',

            style: theme.textTheme
                .headlineMedium
                ?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            label,

            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  // ========================================
  // ตัวกรองสถานะ
  // ========================================

  Widget _filterChip(
    String label,
    _PorterFilter value,
  ) {
    return ChoiceChip(
      label: Text(label),

      selected: _filter == value,

      showCheckmark: false,

      onSelected: (_) {
        setState(() {
          _filter = value;
        });
      },
    );
  }

  // ========================================
  // การ์ดพนักงานเปล
  // ========================================

  Widget _buildPorterCard(
    PorterStatus porter,
  ) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    final statusColor = porter.isUnknown

        ? colors.onSurfaceVariant

        : porter.isBusy

            ? _busyColor

            : _availableColor;

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: _cardDecoration(),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              CircleAvatar(
                radius: 28,

                backgroundColor:
                    colors.primaryContainer,

                child: Icon(
                  Icons.person_outline_rounded,

                  size: 30,

                  color: colors.primary,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      porter.displayName,

                      style:
                          theme.textTheme.titleMedium,
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'รหัสพนักงาน: '
                      '${porter.username}',

                      style:
                          theme.textTheme.bodySmall,
                    ),

                    const SizedBox(height: 12),

                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),

                      decoration: BoxDecoration(
                        color: statusColor.withValues(
                          alpha: 0.10,
                        ),

                        borderRadius:
                            BorderRadius.circular(12),
                      ),

                      child: Row(
                        mainAxisSize:
                            MainAxisSize.min,

                        children: [
                          Icon(
                            Icons.circle,

                            size: 10,

                            color: statusColor,
                          ),

                          const SizedBox(width: 8),

                          Flexible(
                            child: Text(
                              porter.statusLabel,

                              style: theme.textTheme
                                  .labelLarge
                                  ?.copyWith(
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 32),

          Row(
            children: [
              Icon(
                Icons.assignment_outlined,

                color: colors.primary,
              ),

              const SizedBox(width: 10),

              const Expanded(
                child: Text(
                  'งานที่รับผิดชอบอยู่',
                ),
              ),

              Text(
                porter.isUnknown

                    ? '—'

                    : '${porter.activeCount} งาน',

                style: theme.textTheme.titleMedium,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Icon(
                Icons.schedule_rounded,

                size: 18,

                color: colors.onSurfaceVariant,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  porter.updatedAt == null

                      ? 'ยังไม่มีข้อมูลอัปเดต'

                      : 'อัปเดตล่าสุด: '
                          '${_formatTime(porter.updatedAt!)}',

                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========================================
  // ไม่มีข้อมูล
  // ========================================

  Widget _buildEmptyState() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(30),

      decoration: _cardDecoration(),

      child: Column(
        children: [
          Icon(
            Icons.groups_outlined,

            size: 46,

            color: theme.colorScheme.primary,
          ),

          const SizedBox(height: 16),

          Text(
            'ไม่พบพนักงานในรายการ',

            style: theme.textTheme.titleMedium,
          ),

          const SizedBox(height: 8),

          const Text(
            'ลองเปลี่ยนตัวกรองสถานะ',

            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ========================================
  // ข้อความผิดพลาด
  // ========================================

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(
              icon,

              size: 48,

              color: theme.colorScheme.primary,
            ),

            const SizedBox(height: 16),

            Text(
              title,

              textAlign: TextAlign.center,

              style: theme.textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            Text(
              description,

              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    final colors =
        Theme.of(context).colorScheme;

    return BoxDecoration(
      color: colors.surface,

      borderRadius:
          BorderRadius.circular(22),

      border: Border.all(
        color: colors.outlineVariant,
      ),
    );
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();

    String twoDigits(int number) =>
        number.toString().padLeft(2, '0');

    return '${twoDigits(local.day)}/'
        '${twoDigits(local.month)}/'
        '${local.year + 543} '
        '${twoDigits(local.hour)}:'
        '${twoDigits(local.minute)}';
  }
}
