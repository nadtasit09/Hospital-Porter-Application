
import 'package:flutter/material.dart';

import 'app_models.dart';
import 'auth_service.dart';
import 'create_request_page.dart';
import 'demo_data.dart';
import 'login_page.dart';
import 'porter_status_page.dart';
import 'request_repository.dart';

enum _RequestFilter {
  all,
  waiting,
  accepted,
  transporting,
}

enum _HistoryFilter {
  all,
  completed,
  cancelled,
}

class RequesterHomePage extends StatefulWidget {
  final AppUser user;

  const RequesterHomePage({
    super.key,
    required this.user,
  });

  @override
  State<RequesterHomePage> createState() =>
      _RequesterHomePageState();
}

class _RequesterHomePageState
    extends State<RequesterHomePage> {
  int _selectedIndex = 0;
  bool _dialogOpen = false;

  _RequestFilter _filter = _RequestFilter.all;
  _HistoryFilter _historyFilter = _HistoryFilter.all;

  static const _menuLabels = [
    'คำขอปัจจุบัน',
    'ประวัติ',
    'สถานะเปล',
    'ออกจากระบบ',
  ];

  static const _menuIcons = [
    Icons.assignment_outlined,
    Icons.history_rounded,
    Icons.groups_outlined,
    Icons.logout_rounded,
  ];

  static const _cancelReasons = [
    'ไม่ต้องการเคลื่อนย้ายผู้ป่วยแล้ว',
    'สร้างคำขอซ้ำ',
    'ระบุข้อมูลผิดพลาด',
    'ผู้ป่วยยังไม่พร้อม',
    'เปลี่ยนแปลงแผนการตรวจรักษา',
    'อื่น ๆ (ระบุ)',
  ];

  void _selectMenu(int index) {
    if (_dialogOpen) return;

    if (index == 2) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PorterStatusPage(),
        ),
      );
      return;
    }

    if (index == 3) {
      _signOut();
      return;
    }

    setState(() => _selectedIndex = index);
  }

  void _openCreateRequest() {
    if (_dialogOpen) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreateRequestPage(
          user: widget.user,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    if (_dialogOpen) return;

    setState(() => _dialogOpen = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('ออกจากระบบ?'),
          content: const Text(
            'การออกจากระบบไม่ใช่การยกเลิกคำขอ',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              child: const Text('อยู่หน้านี้'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(true),
              child: const Text('ออกจากระบบ'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      await AuthService.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LoginPage(),
        ),
        (route) => false,
      );
    } catch (_) {
      _showMessage(
        'ออกจากระบบไม่สำเร็จ',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _dialogOpen = false);
      }
    }
  }

  // ========================================
  // ยกเลิกคำขอ
  // ========================================

  Future<void> _cancelRequest(
    PorterRequest request,
  ) async {
    if (_dialogOpen || !request.canCancel) return;

    final formKey = GlobalKey<FormState>();

    String? selectedReason;
    String otherReason = '';

    setState(() => _dialogOpen = true);

    try {
      final reason = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final colors = Theme.of(context).colorScheme;

              return AlertDialog(
                insetPadding: const EdgeInsets.all(16),

                title: const Text('ยกเลิกคำขอ'),

                content: SizedBox(
                  width: 460,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: [
                          Text(request.id),
                          const SizedBox(height: 12),

                          _buildRoute(request),

                          const SizedBox(height: 16),

                          const Text(
                            'คำขอจะถูกนำออกจากคิวงาน '
                            'และเก็บไว้ในประวัติ '
                            'ไม่สามารถย้อนกลับได้',
                          ),

                          const SizedBox(height: 20),

                          DropdownButtonFormField<String>(
                            initialValue: selectedReason,
                            isExpanded: true,
                            itemHeight: null,
                            menuMaxHeight: 350,

                            decoration: const InputDecoration(
                              labelText: 'เหตุผลในการยกเลิก',
                              prefixIcon: Icon(
                                Icons.info_outline,
                              ),
                            ),

                            items: _cancelReasons.map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(value),
                                ),
                              ),
                            ).toList(),

                            onChanged: (value) {
                              setDialogState(() {
                                selectedReason = value;
                                otherReason = '';
                              });
                            },

                            validator: (value) =>
                                value == null
                                    ? 'กรุณาเลือกเหตุผล'
                                    : null,
                          ),

                          if (selectedReason ==
                              'อื่น ๆ (ระบุ)') ...[
                            const SizedBox(height: 16),

                            TextFormField(
                              minLines: 2,
                              maxLines: 4,
                              maxLength: 300,

                              decoration:
                                  const InputDecoration(
                                labelText: 'ระบุเหตุผล',
                              ),

                              onChanged: (value) {
                                otherReason = value;
                              },

                              validator: (value) {
                                if (value == null ||
                                    value.trim().isEmpty) {
                                  return 'กรุณาระบุเหตุผล';
                                }
                                return null;
                              },
                            ),
                          ],

                          const SizedBox(height: 12),

                          Text(
                            'ยกเลิกได้เฉพาะคำขอที่ยังไม่มีผู้รับงาน',

                            style: TextStyle(
                              color: colors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(),
                    child: const Text('กลับ'),
                  ),

                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    ),

                    onPressed: () {
                      if (!(formKey.currentState
                              ?.validate() ??
                          false)) {
                        return;
                      }

                      final reason =
                          selectedReason == 'อื่น ๆ (ระบุ)'
                              ? otherReason.trim()
                              : selectedReason!;

                      Navigator.of(dialogContext).pop(reason);
                    },

                    child: const Text('ยืนยันการยกเลิก'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (!mounted || reason == null) return;

      await RequestRepository.instance.cancelRequest(
        requestId: request.id,
        requester: widget.user,
        reason: reason,
      );

      if (!mounted) return;

      setState(() {
        _selectedIndex = 1;
        _historyFilter = _HistoryFilter.cancelled;
      });

      _showMessage('ยกเลิกคำขอสำเร็จ');

    } on StateError catch (error) {
      _showMessage(error.message, isError: true);

    } on ArgumentError catch (_) {
      _showMessage(
        'กรุณาตรวจสอบเหตุผลในการยกเลิก',
        isError: true,
      );

    } catch (error) {
      debugPrint('Cancel Request Error: $error');

      _showMessage(
        'ยกเลิกไม่สำเร็จ '
        'กรุณาตรวจสอบสถานะคำขอล่าสุด',
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() => _dialogOpen = false);
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : null,
        ),
      );
  }

  List<PorterRequest> _filterRequests(
    List<PorterRequest> requests,
  ) {
    return requests.where((request) {
      switch (_filter) {
        case _RequestFilter.all:
          return true;
        case _RequestFilter.waiting:
          return request.status == RequestStatus.waiting;
        case _RequestFilter.accepted:
          return request.status == RequestStatus.accepted;
        case _RequestFilter.transporting:
          return request.status == RequestStatus.transporting;
      }
    }).toList();
  }

  List<PorterRequest> _filterHistory(
    List<PorterRequest> requests,
  ) {
    return requests.where((request) {
      switch (_historyFilter) {
        case _HistoryFilter.all:
          return true;
        case _HistoryFilter.completed:
          return request.status == RequestStatus.completed;
        case _HistoryFilter.cancelled:
          return request.status == RequestStatus.cancelled;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final repository = RequestRepository.instance;

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1000;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('พื้นที่ผู้เรียกบริการ'),
          ),

          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectMenu,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.assignment_outlined),
                      label: 'คำขอ',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_rounded),
                      label: 'ประวัติ',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.groups_outlined),
                      label: 'สถานะเปล',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.logout_rounded),
                      label: 'ออกจากระบบ',
                    ),
                  ],
                ),

          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (desktop) ...[
                  _buildSidebar(),
                  const VerticalDivider(width: 1),
                ],

                Expanded(
                  child: ListenableBuilder(
                    listenable: repository,
                    builder: (context, child) {
                      final requests =
                          repository.requestsFor(widget.user.id);

                      final current = requests
                          .where((request) => !request.isFinished)
                          .toList();

                      final history = requests
                          .where((request) => request.isFinished)
                          .toList();

                      history.sort((a, b) {
                        final first =
                            a.cancelledAt ??
                            a.completedAt ??
                            a.createdAt;

                        final second =
                            b.cancelledAt ??
                            b.completedAt ??
                            b.createdAt;

                        return second.compareTo(first);
                      });

                      return _buildContent(
                        current,
                        history,
                        repository.isLoading,
                        repository.syncError,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebar() {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: 220,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('พื้นที่ทำงาน'),
          ),
          for (var i = 0; i < _menuLabels.length; i++) ...[
            if (i == 3) const Divider(height: 32),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  selected: _selectedIndex == i,
                  selectedTileColor: colors.primaryContainer,
                  enabled: !_dialogOpen,
                  leading: Icon(_menuIcons[i]),
                  title: Text(_menuLabels[i]),
                  onTap: () => _selectMenu(i),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent(
    List<PorterRequest> current,
    List<PorterRequest> history,
    bool isLoading,
    String? syncError,
  ) {
    final theme = Theme.of(context);

    final isHistory = _selectedIndex == 1;
    final unavailable = isLoading || syncError != null;

    final visible = isHistory
        ? _filterHistory(history)
        : _filterRequests(current);

    final waitingCount = current.where(
      (request) => request.status == RequestStatus.waiting,
    ).length;

    final activeCount = current.where(
      (request) => request.isActive,
    ).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: PageStorageKey(
            'requester-page-$_selectedIndex',
          ),
          padding: EdgeInsets.all(
            constraints.maxWidth < 600 ? 16 : 28,
          ),

          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfile(),
                  const SizedBox(height: 16),

                  _buildSyncStatus(isLoading, syncError),

                  const SizedBox(height: 20),

                  if (!isHistory) ...[
                    _buildCreateRequest(),
                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _summaryTile(
                          'รอรับงาน',
                          waitingCount,
                          unavailable,
                          Icons.schedule_rounded,
                        ),
                        _summaryTile(
                          'กำลังดำเนินการ',
                          activeCount,
                          unavailable,
                          Icons.local_hospital_outlined,
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isHistory
                              ? 'ประวัติคำขอของฉัน'
                              : 'ติดตามคำขอ',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),

                      Text(
                        unavailable
                            ? '— รายการ'
                            : '${visible.length} รายการ',
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (isHistory)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _historyChip(
                          'ทั้งหมด',
                          _HistoryFilter.all,
                        ),
                        _historyChip(
                          'เสร็จสิ้น',
                          _HistoryFilter.completed,
                        ),
                        _historyChip(
                          'ยกเลิกแล้ว',
                          _HistoryFilter.cancelled,
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip(
                          'ทั้งหมด',
                          _RequestFilter.all,
                        ),
                        _filterChip(
                          'รอรับงาน',
                          _RequestFilter.waiting,
                        ),
                        _filterChip(
                          'รับงานแล้ว',
                          _RequestFilter.accepted,
                        ),
                        _filterChip(
                          'กำลังเคลื่อนย้าย',
                          _RequestFilter.transporting,
                        ),
                      ],
                    ),

                  const SizedBox(height: 20),

                  if (syncError != null)
                    _messageCard(
                      Icons.cloud_off_outlined,
                      'ไม่สามารถโหลดข้อมูลได้',
                      syncError,
                    )
                  else if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (visible.isEmpty)
                    _messageCard(
                      Icons.assignment_outlined,
                      'ไม่พบรายการ',
                      'ยังไม่มีคำขอที่ตรงกับตัวกรอง',
                    )
                  else
                    LayoutBuilder(
                      builder: (context, cardConstraints) {
                        final twoColumns =
                            cardConstraints.maxWidth >= 900 &&
                            MediaQuery.textScalerOf(context)
                                .scale(1) <= 1.3;

                        final width = twoColumns
                            ? (cardConstraints.maxWidth - 16) / 2
                            : cardConstraints.maxWidth;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final request in visible)
                              SizedBox(
                                key: ValueKey(request.id),
                                width: width,
                                child: _buildRequestCard(request),
                              ),
                          ],
                        );
                      },
                    ),

                  const SizedBox(height: 28),

                  Text(
                    'ระบบทดสอบบริการเปลออนไลน์ • '
                    'กรุณาไม่ใช้ข้อมูลผู้ป่วยจริง',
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

  Widget _buildProfile() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: colors.primary,
            child: Icon(
              Icons.person_outline_rounded,
              color: colors.onPrimary,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ยินดีต้อนรับ'),
                const SizedBox(height: 6),
                Text(
                  widget.user.displayName,
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  DemoData.departmentName(
                    widget.user.departmentId,
                  ),
                ),
                const SizedBox(height: 4),
                Text('รหัสผู้ใช้: ${widget.user.username}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStatus(
    bool isLoading,
    String? syncError,
  ) {
    final colors = Theme.of(context).colorScheme;

    final color = syncError != null
        ? colors.error
        : isLoading
            ? colors.primary
            : Colors.green.shade700;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          Icon(
            syncError != null
                ? Icons.cloud_off_outlined
                : isLoading
                    ? Icons.sync_rounded
                    : Icons.cloud_done_outlined,
            color: color,
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Text(
              syncError != null
                  ? 'ไม่สามารถซิงก์ข้อมูลได้'
                  : isLoading
                      ? 'กำลังโหลดข้อมูลจากฐานข้อมูล'
                      : 'โหลดข้อมูลจากฐานข้อมูลแล้ว',

              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateRequest() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Icon(
              Icons.add_task_rounded,
              size: 32,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'พร้อมเรียกบริการเปล?',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'ระบุจุดรับ จุดส่ง วัตถุประสงค์และอุปกรณ์',
          ),
          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: _dialogOpen
                ? null
                : _openCreateRequest,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 54),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('สร้างคำขอใหม่'),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(
    String label,
    int count,
    bool unavailable,
    IconData icon,
  ) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            unavailable ? '—' : '$count',
            style: theme.textTheme.headlineMedium,
          ),
          Text(label),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    _RequestFilter value,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _historyChip(
    String label,
    _HistoryFilter value,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: _historyFilter == value,
      showCheckmark: false,
      onSelected: (_) =>
          setState(() => _historyFilter = value),
    );
  }

  Color _statusColor(RequestStatus status) {
    switch (status) {
      case RequestStatus.waiting:
        return Colors.orange.shade800;
      case RequestStatus.accepted:
        return Colors.blue.shade700;
      case RequestStatus.transporting:
        return Colors.purple.shade700;
      case RequestStatus.completed:
        return Colors.green.shade700;
      case RequestStatus.cancelled:
        return Theme.of(context).colorScheme.error;
    }
  }

  String _progressMessage(PorterRequest request) {
    switch (request.status) {
      case RequestStatus.waiting:
        return 'รอพนักงานเปลรับคำขอ';
      case RequestStatus.accepted:
        return 'ผู้รับงาน: ${request.porterName ?? '-'}';
      case RequestStatus.transporting:
        return '${request.porterName ?? 'พนักงานเปล'} '
            'กำลังเคลื่อนย้ายผู้ป่วย';
      case RequestStatus.completed:
        return 'เสร็จสิ้นโดย ${request.porterName ?? '-'}';
      case RequestStatus.cancelled:
        return 'คำขอนี้ถูกยกเลิกแล้ว';
    }
  }

  Widget _buildRequestCard(PorterRequest request) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _statusColor(request.status);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment:
                      WrapCrossAlignment.center,
                  children: [
                    Text(
                      request.id,
                      style: theme.textTheme.titleSmall,
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        request.statusLabel,
                        style: TextStyle(color: statusColor),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  'สร้างเมื่อ ${_formatTime(request.createdAt)}',
                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 16),

                _buildRoute(request),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(request.equipment)),
                    if (request.needsOxygen)
                      const Chip(
                        label: Text('ต้องใช้ออกซิเจน'),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                if (!request.isCancelled)
                  _buildProgress(request.status)
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'เหตุผล: ${request.cancelReason ?? 'ไม่ได้ระบุ'}',
                      style: TextStyle(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                Text(
                  _progressMessage(request),
                  style: TextStyle(color: statusColor),
                ),

                if (request.canCancel) ...[
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _dialogOpen
                          ? null
                          : () => _cancelRequest(request),

                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.error,
                        side: BorderSide(color: colors.error),
                        minimumSize: const Size(0, 48),
                      ),

                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('ยกเลิกคำขอ'),
                    ),
                  ),
                ],
              ],
            ),
          ),

          Theme(
            data: theme.copyWith(
              dividerColor: Colors.transparent,
            ),
            child: ExpansionTile(
              key: PageStorageKey(
                'requester-detail-${request.id}',
              ),
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 20),
              childrenPadding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 20),
              expandedCrossAxisAlignment:
                  CrossAxisAlignment.start,
              title: const Text('รายละเอียดและประวัติ'),
              children: [
                const Divider(),

                _detail(
                  'วัตถุประสงค์ / ข้อควรระวัง',
                  request.patientDescription,
                ),

                _detail('อุปกรณ์', request.equipment),

                _detail(
                  'ออกซิเจน',
                  request.needsOxygen
                      ? 'ต้องใช้'
                      : 'ไม่ต้องใช้',
                ),

                if (request.porterName != null)
                  _detail(
                    'ผู้รับผิดชอบ',
                    request.porterName!,
                  ),

                if (request.acceptedAt != null)
                  _detail(
                    'รับงานเมื่อ',
                    _formatTime(request.acceptedAt!),
                  ),

                if (request.startedAt != null)
                  _detail(
                    'เริ่มเคลื่อนย้าย',
                    _formatTime(request.startedAt!),
                  ),

                if (request.completedAt != null)
                  _detail(
                    'เสร็จสิ้นเมื่อ',
                    _formatTime(request.completedAt!),
                  ),

                if (request.cancelledAt != null)
                  _detail(
                    'ยกเลิกเมื่อ',
                    _formatTime(request.cancelledAt!),
                  ),

                if (request.isCancelled)
                  _detail(
                    'เหตุผลในการยกเลิก',
                    request.cancelReason ?? 'ไม่ได้ระบุ',
                  ),

                if (request.events.isNotEmpty) ...[
                  const Divider(height: 32),

                  Text(
                    'ลำดับเหตุการณ์',
                    style: theme.textTheme.titleMedium,
                  ),

                  for (final event in request.events)
                    _detail(
                      event.action,
                      '${event.actorName}\n'
                      '${_formatTime(event.occurredAt)}',
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoute(PorterRequest request) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _routePoint(
            Icons.radio_button_checked,
            'จุดรับผู้ป่วย',
            request.pickupLocation,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 8,
            ),
            child: Icon(
              Icons.arrow_downward_rounded,
              color: colors.primary,
            ),
          ),

          _routePoint(
            Icons.location_on_rounded,
            'จุดหมายปลายทาง',
            request.destinationLabel,
          ),
        ],
      ),
    );
  }

  Widget _routePoint(
    IconData icon,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 4),
              Text(value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgress(RequestStatus status) {
    final colors = Theme.of(context).colorScheme;

    final step = switch (status) {
      RequestStatus.waiting => 0,
      RequestStatus.accepted => 1,
      RequestStatus.transporting => 2,
      RequestStatus.completed => 3,
      RequestStatus.cancelled => -1,
    };

    if (step < 0) return const SizedBox.shrink();

    const labels = [
      'รอรับงาน',
      'รับงาน',
      'เคลื่อนย้าย',
      'เสร็จสิ้น',
    ];

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              CircleAvatar(
                radius: 13,
                backgroundColor: i <= step
                    ? colors.primary
                    : colors.surfaceContainerHighest,

                child: Icon(
                  i < step || step == 3
                      ? Icons.check
                      : Icons.circle,
                  size: i == step && step != 3 ? 8 : 14,
                  color: i <= step
                      ? colors.onPrimary
                      : colors.onSurfaceVariant,
                ),
              ),

              if (i < 3)
                Expanded(
                  child: Container(
                    height: 3,
                    color: i < step
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
            ],
          ],
        ),

        const SizedBox(height: 8),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Text(
                  labels[i],
                  textAlign: i == 0
                      ? TextAlign.left
                      : i == 3
                          ? TextAlign.right
                          : TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _detail(String label, String value) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget _messageCard(
    IconData icon,
    String title,
    String message,
  ) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(icon, size: 42),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    final colors = Theme.of(context).colorScheme;

    return BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: colors.outlineVariant),
    );
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();

    String two(int number) =>
        number.toString().padLeft(2, '0');

    return '${two(local.day)}/${two(local.month)}/'
        '${local.year + 543} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
