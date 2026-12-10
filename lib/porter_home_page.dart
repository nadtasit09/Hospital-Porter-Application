
import 'package:flutter/material.dart';

import 'app_models.dart';
import 'auth_service.dart';
import 'demo_data.dart';
import 'login_page.dart';
import 'request_repository.dart';

enum _JobAction {
  accept,
  start,
  complete,
  release,
}

class PorterHomePage extends StatefulWidget {
  final AppUser user;

  const PorterHomePage({
    super.key,
    required this.user,
  });

  @override
  State<PorterHomePage> createState() =>
      _PorterHomePageState();
}

class _PorterHomePageState extends State<PorterHomePage> {
  int _selectedIndex = 0;
  bool _dialogOpen = false;

  static const _menuLabels = [
    'งานรอรับ',
    'งานของฉัน',
    'ประวัติ',
    'ออกจากระบบ',
  ];

  static const _menuIcons = [
    Icons.inbox_outlined,
    Icons.assignment_ind_outlined,
    Icons.history_rounded,
    Icons.logout_rounded,
  ];

  void _selectMenu(int index) {
    if (_dialogOpen) return;

    if (index == 3) {
      _signOut();
      return;
    }

    setState(() => _selectedIndex = index);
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
            'งานที่รับไว้ยังผูกกับบัญชีเดิม '
            'การออกจากระบบไม่ใช่การคืนงาน',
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

  Future<void> _performAction(
    PorterRequest request,
    _JobAction action,
  ) async {
    if (_dialogOpen || request.isCancelled) return;

    final title = switch (action) {
      _JobAction.accept => 'รับงาน',
      _JobAction.start => 'เริ่มเคลื่อนย้าย',
      _JobAction.complete => 'เสร็จสิ้นงาน',
      _JobAction.release => 'คืนงานเข้าคิว',
    };

    final description = switch (action) {
      _JobAction.accept =>
        'ยืนยันให้คุณเป็นผู้รับผิดชอบงานนี้',
      _JobAction.start =>
        'ยืนยันเมื่อเริ่มเคลื่อนย้ายผู้ป่วยแล้ว',
      _JobAction.complete =>
        'ยืนยันเมื่อส่งมอบผู้ป่วยเรียบร้อยแล้ว',
      _JobAction.release =>
        'งานจะกลับไปรอพนักงานคนอื่นรับอีกครั้ง',
    };

    final reasonKey = GlobalKey<FormState>();
    String reason = '';

    setState(() => _dialogOpen = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (dialogContext) => AlertDialog(
          insetPadding: const EdgeInsets.all(16),
          title: Text('ยืนยัน$title'),

          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Form(
                key: reasonKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      request.id,
                      style: Theme.of(dialogContext)
                          .textTheme
                          .titleMedium,
                    ),

                    const SizedBox(height: 16),

                    _buildRoute(request),

                    _detail('อุปกรณ์', request.equipment),

                    _detail(
                      'ออกซิเจน',
                      request.needsOxygen
                          ? 'ต้องใช้'
                          : 'ไม่ต้องใช้',
                    ),

                    _detail(
                      'วัตถุประสงค์ / ข้อควรระวัง',
                      request.patientDescription,
                    ),

                    const Divider(height: 32),

                    Text(description),

                    if (action == _JobAction.release) ...[
                      const SizedBox(height: 20),

                      TextFormField(
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          labelText: 'เหตุผลในการคืนงาน',
                        ),
                        onChanged: (value) => reason = value,
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'กรุณาระบุเหตุผล';
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              child: const Text('กลับ'),
            ),

            FilledButton(
              onPressed: () {
                if (action == _JobAction.release &&
                    !(reasonKey.currentState?.validate() ??
                        false)) {
                  return;
                }

                Navigator.of(dialogContext).pop(true);
              },
              child: Text(title),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final repository = RequestRepository.instance;

      switch (action) {
        case _JobAction.accept:
          await repository.acceptRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;

        case _JobAction.start:
          await repository.startRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;

        case _JobAction.complete:
          await repository.completeRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;

        case _JobAction.release:
          await repository.releaseRequest(
            requestId: request.id,
            porter: widget.user,
            reason: reason,
          );
          break;
      }

      if (!mounted) return;

      setState(() {
        _selectedIndex = switch (action) {
          _JobAction.accept => 1,
          _JobAction.start => 1,
          _JobAction.complete => 2,
          _JobAction.release => 0,
        };
      });

      _showMessage('${request.id} • บันทึก$titleสำเร็จ');

    } on StateError catch (error) {
      _showMessage(error.message, isError: true);

    } on ArgumentError catch (_) {
      _showMessage(
        'กรุณาตรวจสอบข้อมูลและเหตุผล',
        isError: true,
      );

    } catch (error) {
      debugPrint('Porter Action Error: $error');

      _showMessage(
        'ทำรายการไม่สำเร็จ '
        'คำขออาจถูกยกเลิกหรือมีผู้รับงานแล้ว '
        'กรุณาตรวจสอบรายการล่าสุด',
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

  @override
  Widget build(BuildContext context) {
    final repository = RequestRepository.instance;

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1000;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('พื้นที่พนักงานเปล'),
          ),

          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectMenu,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.inbox_outlined),
                      label: 'งานรอรับ',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.assignment_ind_outlined),
                      label: 'งานของฉัน',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_rounded),
                      label: 'ประวัติ',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.logout_rounded),
                      label: 'ออกจากระบบ',
                    ),
                  ],
                ),

          body: SafeArea(
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                if (desktop) ...[
                  _buildSidebar(),
                  const VerticalDivider(width: 1),
                ],

                Expanded(
                  child: ListenableBuilder(
                    listenable: repository,

                    builder: (context, child) {
                      final waiting =
                          repository.waitingRequests;

                      final active = repository.jobsForPorter(
                        widget.user.id,
                      );

                      final completed =
                          repository.completedJobsForPorter(
                        widget.user.id,
                      );

                      final visible = switch (_selectedIndex) {
                        0 => waiting,
                        1 => active,
                        _ => completed,
                      };

                      return _buildContent(
                        visible,
                        waiting.length,
                        active.length,
                        completed.length,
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
    List<PorterRequest> requests,
    int waitingCount,
    int activeCount,
    int completedCount,
    bool isLoading,
    String? syncError,
  ) {
    final theme = Theme.of(context);
    final unavailable = isLoading || syncError != null;

    const subtitles = [
      'ตรวจสอบจุดรับ จุดส่ง และอุปกรณ์ก่อนรับงาน',
      'เริ่มเคลื่อนย้าย จบงาน หรือคืนงาน',
      'ประวัติงานเสร็จสิ้น เรียงจากรายการล่าสุด',
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: PageStorageKey(
            'porter-page-$_selectedIndex',
          ),
          padding: EdgeInsets.all(
            constraints.maxWidth < 600 ? 16 : 28,
          ),

          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                children: [
                  _buildOverview(
                    waitingCount,
                    activeCount,
                    completedCount,
                    unavailable,
                  ),

                  const SizedBox(height: 16),

                  _buildSyncStatus(isLoading, syncError),

                  const SizedBox(height: 28),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _menuLabels[_selectedIndex],
                          style: theme.textTheme.titleLarge,
                        ),
                      ),

                      Text(
                        unavailable
                            ? '— รายการ'
                            : '${requests.length} รายการ',
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(subtitles[_selectedIndex]),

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

                  else if (requests.isEmpty)
                    _messageCard(
                      _menuIcons[_selectedIndex],
                      'ยังไม่มีรายการงาน',
                      'รายการงานจะแสดงที่นี่โดยอัตโนมัติ',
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
                            for (final request in requests)
                              SizedBox(
                                key: ValueKey(request.id),
                                width: width,
                                child: _buildJobCard(request),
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

  Widget _buildOverview(
    int waitingCount,
    int activeCount,
    int completedCount,
    bool unavailable,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final busy = activeCount > 0;

    final statusColor = unavailable
        ? colors.onSurfaceVariant
        : busy
            ? const Color(0xFF146C2E)
            : const Color(0xFFB3261E);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: colors.primary,
                child: Icon(
                  Icons.badge_outlined,
                  size: 32,
                  color: colors.onPrimary,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('พนักงานบริการเปล'),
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
                    Text(
                      'รหัสพนักงาน: ${widget.user.username}',
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Icon(Icons.circle, color: statusColor, size: 12),
              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  unavailable
                      ? 'ยังไม่ทราบสถานะงาน'
                      : busy
                          ? 'กำลังปฏิบัติหน้าที่'
                          : 'ว่าง',

                  style: TextStyle(color: statusColor),
                ),
              ),
            ],
          ),

          const Divider(height: 32),

          Wrap(
            spacing: 28,
            runSpacing: 16,
            children: [
              _countItem(
                'รอรับ',
                waitingCount,
                unavailable,
                Icons.inbox_outlined,
              ),
              _countItem(
                'งานของฉัน',
                activeCount,
                unavailable,
                Icons.assignment_outlined,
              ),
              _countItem(
                'เสร็จสิ้น',
                completedCount,
                unavailable,
                Icons.check_circle_outline,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            'สถานะคำนวณจากงานที่รับไว้ ไม่ใช่สถานะออนไลน์',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _countItem(
    String label,
    int count,
    bool unavailable,
    IconData icon,
  ) {
    final theme = Theme.of(context);

    return Column(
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
                      ? 'กำลังโหลดข้อมูลคำขอ'
                      : 'โหลดข้อมูลจากฐานข้อมูลแล้ว',

              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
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

  Widget _buildJobCard(PorterRequest request) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusColor = _statusColor(request.status);

    final _JobAction? action = switch (request.status) {
      RequestStatus.waiting => _JobAction.accept,
      RequestStatus.accepted => _JobAction.start,
      RequestStatus.transporting => _JobAction.complete,
      RequestStatus.completed => null,
      RequestStatus.cancelled => null,
    };

    final buttonLabel = switch (request.status) {
      RequestStatus.waiting => 'รับงานนี้',
      RequestStatus.accepted => 'เริ่มเคลื่อนย้าย',
      RequestStatus.transporting => 'เสร็จสิ้นงาน',
      RequestStatus.completed => '',
      RequestStatus.cancelled => '',
    };

    final buttonIcon = switch (request.status) {
      RequestStatus.waiting =>
        Icons.assignment_turned_in_outlined,
      RequestStatus.accepted => Icons.play_arrow_rounded,
      RequestStatus.transporting =>
        Icons.check_circle_outline,
      RequestStatus.completed => Icons.check_rounded,
      RequestStatus.cancelled => Icons.cancel_outlined,
    };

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

                Row(
                  children: [
                    Icon(
                      Icons.apartment_rounded,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        DemoData.departmentName(
                          request.departmentId,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                _buildRoute(request),

                const SizedBox(height: 16),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: Icon(
                        request.equipment == 'รถเข็นนั่ง'
                            ? Icons.accessible_rounded
                            : Icons.bed_outlined,
                        size: 18,
                      ),
                      label: Text(request.equipment),
                    ),

                    if (request.needsOxygen)
                      Chip(
                        avatar: Icon(
                          Icons.air_rounded,
                          color: colors.error,
                          size: 18,
                        ),
                        label: const Text('ต้องใช้ออกซิเจน'),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'วัตถุประสงค์ / ข้อควรระวัง',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(request.patientDescription),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _buildProgress(request.status),

                const SizedBox(height: 16),

                if (action != null)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _dialogOpen
                          ? null
                          : () => _performAction(
                                request,
                                action,
                              ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                      ),
                      icon: Icon(buttonIcon),
                      label: Text(buttonLabel),
                    ),
                  ),

                if (request.status ==
                    RequestStatus.accepted) ...[
                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _dialogOpen
                          ? null
                          : () => _performAction(
                                request,
                                _JobAction.release,
                              ),
                      icon: const Icon(
                        Icons.assignment_return_outlined,
                      ),
                      label: const Text('คืนงานเข้าคิว'),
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
                'porter-detail-${request.id}',
              ),

              tilePadding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),

              childrenPadding: const EdgeInsets.fromLTRB(
                20, 0, 20, 20,
              ),

              expandedCrossAxisAlignment:
                  CrossAxisAlignment.start,

              title: const Text('รายละเอียดและประวัติ'),

              children: [
                const Divider(),

                _detail('ผู้เรียกบริการ', request.requesterName),

                _detail('จุดรับผู้ป่วย', request.pickupLocation),

                _detail(
                  'จุดหมายปลายทาง',
                  request.destinationLabel,
                ),

                _detail(
                  'วัตถุประสงค์ / ข้อควรระวัง',
                  request.patientDescription,
                ),

                _detail(
                  'ออกซิเจน',
                  request.needsOxygen
                      ? 'ต้องใช้'
                      : 'ไม่ต้องใช้',
                ),

                if (request.porterName != null)
                  _detail('ผู้รับผิดชอบ', request.porterName!),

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
            'ต้นทาง • จุดรับผู้ป่วย',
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
            'ปลายทาง • จุดส่งผู้ป่วย',
            request.destinationLabel,
          ),

          if (!request.hasDestination) ...[
            const SizedBox(height: 12),

            Text(
              'คำขอนี้ยังไม่ระบุปลายทาง '
              'กรุณาสอบถามผู้เรียกก่อนเคลื่อนย้าย',

              style: TextStyle(color: colors.error),
            ),
          ],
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
              Text(label, style: theme.textTheme.labelMedium),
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
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: colors.primary),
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

  String _formatTime(DateTime value) {
    final local = value.toLocal();

    String two(int number) =>
        number.toString().padLeft(2, '0');

    return '${two(local.day)}/${two(local.month)}/'
        '${local.year + 543} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
