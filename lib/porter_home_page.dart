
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
  State<PorterHomePage> createState() => _PorterHomePageState();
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

    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _signOut() async {
    if (_dialogOpen) return;

    setState(() {
      _dialogOpen = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('ออกจากระบบ?'),
          content: const Text(
            'งานที่รับไว้ยังผูกกับบัญชีเดิม '
            'การออกจากระบบไม่ใช่การยกเลิกหรือคืนงาน',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('อยู่หน้านี้'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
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
        'ออกจากระบบไม่สำเร็จ กรุณาลองอีกครั้ง',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _dialogOpen = false;
        });
      }
    }
  }

  Future<void> _performAction(
    PorterRequest request,
    _JobAction action,
  ) async {
    if (_dialogOpen) return;

    final String title;
    final String description;

    switch (action) {
      case _JobAction.accept:
        title = 'รับงาน';
        description = 'ยืนยันให้คุณเป็นผู้รับผิดชอบงานนี้';
        break;
      case _JobAction.start:
        title = 'เริ่มเคลื่อนย้าย';
        description = 'ยืนยันเมื่อเริ่มเคลื่อนย้ายผู้ป่วยแล้ว';
        break;
      case _JobAction.complete:
        title = 'เสร็จสิ้นงาน';
        description =
            'ยืนยันเมื่อเคลื่อนย้ายและส่งมอบเรียบร้อยแล้ว '
            'งานจะย้ายไปประวัติ';
        break;
      case _JobAction.release:
        title = 'คืนงานเข้าคิว';
        description =
            'งานจะกลับไปรอพนักงานเปลรับอีกครั้ง '
            'โดยเก็บชื่อผู้คืน เวลา และเหตุผลไว้ในประวัติ';
        break;
    }

    final reasonFormKey = GlobalKey<FormState>();
    String reason = '';

    setState(() {
      _dialogOpen = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            insetPadding: const EdgeInsets.all(16),
            title: Text('ยืนยัน$title'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: reasonFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.id,
                        style: Theme.of(dialogContext)
                            .textTheme
                            .titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Text('จุดรับ: ${request.pickupLocation}'),
                      const SizedBox(height: 8),
                      Text('อุปกรณ์: ${request.equipment}'),
                      const SizedBox(height: 16),
                      Text(description),

                      if (action == _JobAction.release) ...[
                        const SizedBox(height: 20),
                        TextFormField(
                          autofocus: true,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 300,
                          decoration: const InputDecoration(
                            labelText: 'เหตุผลในการคืนงาน',
                            hintText: 'ระบุเหตุผลให้ผู้เกี่ยวข้องทราบ',
                            alignLabelWithHint: true,
                          ),
                          onChanged: (value) {
                            reason = value;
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
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(false);
                },
                child: const Text('กลับ'),
              ),
              FilledButton(
                onPressed: () {
                  if (action == _JobAction.release &&
                      !(reasonFormKey.currentState?.validate() ??
                          false)) {
                    return;
                  }

                  Navigator.of(dialogContext).pop(true);
                },
                child: Text(title),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      final repository = RequestRepository.instance;

      switch (action) {
        case _JobAction.accept:
          repository.acceptRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;
        case _JobAction.start:
          repository.startRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;
        case _JobAction.complete:
          repository.completeRequest(
            requestId: request.id,
            porter: widget.user,
          );
          break;
        case _JobAction.release:
          repository.releaseRequest(
            requestId: request.id,
            porter: widget.user,
            reason: reason,
          );
          break;
      }

      _showMessage('${request.id} • บันทึก$titleแล้ว');
    } on StateError catch (error) {
      _showMessage(error.message, isError: true);
    } on ArgumentError catch (_) {
      _showMessage(
        'กรุณาตรวจสอบข้อมูลหรือเหตุผลในการทำรายการ',
        isError: true,
      );
    } catch (_) {
      _showMessage(
        'ทำรายการไม่สำเร็จ กรุณาลองอีกครั้ง',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _dialogOpen = false;
        });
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
        final desktopLayout = constraints.maxWidth >= 1000;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('พื้นที่พนักงานเปล'),
          ),
          bottomNavigationBar: desktopLayout
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectMenu,
                  labelBehavior:
                      NavigationDestinationLabelBehavior.alwaysShow,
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (desktopLayout) ...[
                  _buildSidebar(),
                  const VerticalDivider(width: 1, thickness: 1),
                ],
                Expanded(
                  child: ListenableBuilder(
                    listenable: repository,
                    builder: (context, child) {
                      final waiting = repository.waitingRequests;
                      final active = repository.jobsForPorter(
                        widget.user.id,
                      );
                      final history =
                          repository.completedJobsForPorter(
                        widget.user.id,
                      );

                      final List<PorterRequest> visible;

                      switch (_selectedIndex) {
                        case 0:
                          visible = waiting;
                          break;
                        case 1:
                          visible = active;
                          break;
                        default:
                          visible = history;
                      }

                      return _buildContent(
                        requests: visible,
                        waitingCount: waiting.length,
                        activeCount: active.length,
                        completedCount: history.length,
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SizedBox(
      width: 220,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'พื้นที่ทำงาน',
              style: theme.textTheme.bodySmall,
            ),
          ),
          for (var index = 0; index < _menuLabels.length; index++) ...[
            if (index == 3) const Divider(height: 32),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                enabled: !_dialogOpen,
                selected: _selectedIndex == index,
                selectedTileColor: colors.primaryContainer,
                selectedColor: colors.onPrimaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: Icon(_menuIcons[index]),
                title: Text(_menuLabels[index]),
                onTap: () => _selectMenu(index),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent({
    required List<PorterRequest> requests,
    required int waitingCount,
    required int activeCount,
    required int completedCount,
  }) {
    final theme = Theme.of(context);

    const subtitles = [
      'ตรวจจุดรับและอุปกรณ์ก่อนรับงาน',
      'เริ่มงาน จบงาน หรือคืนงานก่อนเริ่มเคลื่อนย้าย',
      'งานเสร็จสิ้น เรียงจากรายการล่าสุด',
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth < 600 ? 16.0 : 28.0;

        return SingleChildScrollView(
          key: PageStorageKey<String>('porter-page-$_selectedIndex'),
          padding: EdgeInsets.all(padding),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOverview(
                    waitingCount,
                    activeCount,
                    completedCount,
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _menuLabels[_selectedIndex],
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${requests.length} รายการ',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitles[_selectedIndex],
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),

                  if (requests.isEmpty)
                    _buildEmptyState()
                  else
                    LayoutBuilder(
                      builder: (context, cardConstraints) {
                        final largeText =
                            MediaQuery.textScalerOf(context)
                                    .scale(1) >
                                1.3;

                        final twoColumns =
                            cardConstraints.maxWidth >= 820 &&
                                !largeText;

                        final cardWidth = twoColumns
                            ? (cardConstraints.maxWidth - 16) / 2
                            : cardConstraints.maxWidth;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: requests.map((request) {
                            return SizedBox(
                              width: cardWidth,
                              child: _buildJobCard(request),
                            );
                          }).toList(),
                        );
                      },
                    ),

                  const SizedBox(height: 28),
                  Text(
                    'ระบบจำลอง • ข้อมูลอยู่ในหน่วยความจำ\n'
                    'การรีเฟรชหรือเริ่มแอปใหม่จะล้างรายการ',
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
  ) {
    final theme = Theme.of(context);
    final isBusy = activeCount > 0;

    // สีตามใบงาน
    final statusColor = isBusy
        ? const Color(0xFF146C2E)
        : const Color(0xFFB3261E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.user.displayName,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            DemoData.departmentName(widget.user.departmentId),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.circle, size: 12, color: statusColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBusy ? 'กำลังปฏิบัติหน้าที่' : 'ว่าง',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          Wrap(
            spacing: 32,
            runSpacing: 16,
            children: [
              _countItem('รอรับ', waitingCount),
              _countItem('งานของฉัน', activeCount),
              _countItem('เสร็จสิ้น', completedCount),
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

  Widget _countItem(String label, int count) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _buildJobCard(PorterRequest request) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final _JobAction? action;
    final String buttonLabel;

    switch (request.status) {
      case RequestStatus.waiting:
        action = _JobAction.accept;
        buttonLabel = 'รับงานนี้';
        break;
      case RequestStatus.accepted:
        action = _JobAction.start;
        buttonLabel = 'เริ่มเคลื่อนย้าย';
        break;
      case RequestStatus.transporting:
        action = _JobAction.complete;
        buttonLabel = 'เสร็จสิ้นงาน';
        break;
      case RequestStatus.completed:
        action = null;
        buttonLabel = '';
        break;
    }

    return Container(
      key: ValueKey('card-${request.id}'),
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      request.id,
                      style: theme.textTheme.titleMedium,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        request.statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'สร้างเมื่อ ${_formatTime(request.createdAt)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                Text(
                  request.pickupLocation,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  DemoData.departmentName(request.departmentId),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(request.equipment)),
                    if (request.needsOxygen)
                      const Chip(label: Text('ต้องใช้ออกซิเจน')),
                  ],
                ),

                if (action != null) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _dialogOpen
                          ? null
                          : () => _performAction(request, action!),
                      child: Text(buttonLabel),
                    ),
                  ),
                ],

                // คืนงานได้เฉพาะก่อนเริ่มเคลื่อนย้าย
                if (request.status == RequestStatus.accepted) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _dialogOpen
                          ? null
                          : () => _performAction(
                                request,
                                _JobAction.release,
                              ),
                      child: const Text('คืนงานเข้าคิว'),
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
              key: PageStorageKey<String>(
                'porter-detail-${request.id}',
              ),
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 4,
              ),
              childrenPadding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 20),
              expandedCrossAxisAlignment:
                  CrossAxisAlignment.start,
              title: Text(
                'รายละเอียดและประวัติ',
                style: theme.textTheme.bodyMedium,
              ),
              children: [
                const Divider(),
                _detail('ผู้เรียก', request.requesterName),
                _detail('ลักษณะผู้ป่วย', request.patientDescription),
                _detail(
                  'ออกซิเจน',
                  request.needsOxygen ? 'ต้องใช้' : 'ไม่ต้องใช้',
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
                  const Divider(),
                  Text(
                    'ลำดับเหตุการณ์',
                    style: theme.textTheme.titleSmall,
                  ),
                  ...request.events.map(
                    (event) => _detail(
                      event.action,
                      '${event.actorName}\n'
                      '${_formatTime(event.occurredAt)}',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);

    const titles = [
      'ยังไม่มีงานรอรับ',
      'ไม่มีงานที่กำลังทำ',
      'ยังไม่มีประวัติงานเสร็จสิ้น',
    ];

    const descriptions = [
      'คำขอใหม่และงานที่ถูกคืนเข้าคิวจะแสดงที่นี่',
      'งานที่คุณรับจะอยู่ที่นี่จนกว่าจะเสร็จสิ้นหรือคืนงาน',
      'งานที่ทำเสร็จแล้วจะแสดงพร้อมประวัติเหตุการณ์',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 42,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            titles[_selectedIndex],
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            descriptions[_selectedIndex],
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }

  String _formatTime(DateTime value) {
    String twoDigits(int number) =>
        number.toString().padLeft(2, '0');

    return '${twoDigits(value.day)}/'
        '${twoDigits(value.month)}/'
        '${value.year + 543} '
        '${twoDigits(value.hour)}:'
        '${twoDigits(value.minute)}';
  }
}
