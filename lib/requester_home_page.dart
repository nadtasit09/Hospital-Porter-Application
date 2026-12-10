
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

class RequesterHomePage extends StatefulWidget {
  final AppUser user;

  const RequesterHomePage({
    super.key,
    required this.user,
  });

  @override
  State<RequesterHomePage> createState() => _RequesterHomePageState();
}

class _RequesterHomePageState extends State<RequesterHomePage> {
  int _selectedIndex = 0;
  bool _signOutDialogOpen = false;

  _RequestFilter _filter = _RequestFilter.all;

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

  void _selectMenu(int index) {
    if (_signOutDialogOpen) return;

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

    setState(() {
      _selectedIndex = index;
    });
  }

  void _openCreateRequest() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreateRequestPage(user: widget.user),
      ),
    );
  }

  Future<void> _signOut() async {
    if (_signOutDialogOpen) return;

    setState(() {
      _signOutDialogOpen = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('ออกจากระบบ?'),
          content: const Text(
            'คุณจะกลับไปหน้าเข้าสู่ระบบ '
            'การออกจากระบบไม่ใช่การยกเลิกคำขอ',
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
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ออกจากระบบไม่สำเร็จ กรุณาลองอีกครั้ง'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _signOutDialogOpen = false;
        });
      }
    }
  }

  List<PorterRequest> _filterRequests(
    List<PorterRequest> requests,
  ) {
    switch (_filter) {
      case _RequestFilter.all:
        return requests;
      case _RequestFilter.waiting:
        return requests
            .where(
              (request) => request.status == RequestStatus.waiting,
            )
            .toList();
      case _RequestFilter.accepted:
        return requests
            .where(
              (request) => request.status == RequestStatus.accepted,
            )
            .toList();
      case _RequestFilter.transporting:
        return requests
            .where(
              (request) =>
                  request.status == RequestStatus.transporting,
            )
            .toList();
    }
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
            title: const Text('พื้นที่ผู้เรียก'),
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
                if (desktopLayout) ...[
                  _buildSidebar(),
                  const VerticalDivider(width: 1, thickness: 1),
                ],
                Expanded(
                  child: ListenableBuilder(
                    listenable: repository,
                    builder: (context, child) {
                      final requests = repository.requestsFor(
                        widget.user.id,
                      );

                      final current = requests
                          .where(
                            (request) =>
                                request.status !=
                                RequestStatus.completed,
                          )
                          .toList();

                      final history = requests
                          .where(
                            (request) =>
                                request.status ==
                                RequestStatus.completed,
                          )
                          .toList();

                      history.sort((first, second) {
                        final firstTime =
                            first.completedAt ?? first.createdAt;
                        final secondTime =
                            second.completedAt ?? second.createdAt;

                        return secondTime.compareTo(firstTime);
                      });

                      return _buildContent(
                        current: current,
                        history: history,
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
                enabled: !_signOutDialogOpen,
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
    required List<PorterRequest> current,
    required List<PorterRequest> history,
  }) {
    final theme = Theme.of(context);
    final isHistory = _selectedIndex == 1;

    final visible = isHistory ? history : _filterRequests(current);

    final waitingCount = current
        .where(
          (request) => request.status == RequestStatus.waiting,
        )
        .length;

    final activeCount =
        current.where((request) => request.isActive).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth < 600 ? 16.0 : 28.0;

        return SingleChildScrollView(
          key: PageStorageKey<String>(
            'requester-page-$_selectedIndex',
          ),
          padding: EdgeInsets.all(padding),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'สวัสดี ${widget.user.displayName}',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DemoData.departmentName(
                      widget.user.departmentId,
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),

                  if (!isHistory) ...[
                    _buildCreateRequest(),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _summaryTile('รอรับงาน', waitingCount),
                        _summaryTile(
                          'กำลังดำเนินการ',
                          activeCount,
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
                      const SizedBox(width: 12),
                      Text(
                        '${isHistory ? history.length : current.length}'
                        ' รายการ',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (!isHistory)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip('ทั้งหมด', _RequestFilter.all),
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
                    )
                  else
                    Text(
                      'งานเสร็จสิ้น เรียงจากรายการล่าสุด',
                      style: theme.textTheme.bodyMedium,
                    ),

                  const SizedBox(height: 20),

                  if (visible.isEmpty)
                    _buildEmptyState(isHistory)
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

                        final width = twoColumns
                            ? (cardConstraints.maxWidth - 16) / 2
                            : cardConstraints.maxWidth;

                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: visible.map((request) {
                            return SizedBox(
                              width: width,
                              child: _buildRequestCard(request),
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

  Widget _buildCreateRequest() {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'พร้อมเรียกบริการเปล?',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'ระบุจุดรับ รถเข็น และข้อมูลที่จำเป็น'
            'สำหรับการเคลื่อนย้าย',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openCreateRequest,
              icon: const Icon(Icons.add_rounded),
              label: const Text('สร้างคำขอใหม่'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(String label, int count) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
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
      ),
    );
  }

  Widget _filterChip(String label, _RequestFilter value) {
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

  String _progressMessage(PorterRequest request) {
    switch (request.status) {
      case RequestStatus.waiting:
        return 'รอพนักงานเปลรับคำขอ';
      case RequestStatus.accepted:
        return 'ผู้รับงาน: ${request.porterName ?? 'ไม่พบชื่อ'}';
      case RequestStatus.transporting:
        return '${request.porterName ?? 'พนักงานเปล'} '
            'กำลังเคลื่อนย้ายผู้ป่วย';
      case RequestStatus.completed:
        return 'เสร็จสิ้นโดย '
            '${request.porterName ?? 'ไม่พบชื่อผู้รับผิดชอบ'}';
    }
  }

  Widget _buildRequestCard(PorterRequest request) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      key: ValueKey('requester-card-${request.id}'),
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          key: PageStorageKey<String>(
            'requester-detail-${request.id}',
          ),
          tilePadding: const EdgeInsets.all(20),
          childrenPadding:
              const EdgeInsets.fromLTRB(20, 0, 20, 20),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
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
              const SizedBox(height: 16),
              Text(
                request.pickupLocation,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${request.equipment}'
                '${request.needsOxygen ? ' • ใช้ออกซิเจน' : ''}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _progressMessage(request),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: request.status == RequestStatus.waiting
                    ? colors.onSurfaceVariant
                    : colors.primary,
              ),
            ),
          ),
          children: [
            const Divider(),
            _detail('ลักษณะผู้ป่วย', request.patientDescription),
            _detail(
              'ออกซิเจน',
              request.needsOxygen ? 'ต้องใช้' : 'ไม่ต้องใช้',
            ),
            _detail(
              'สร้างคำขอ',
              _formatTime(request.createdAt),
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

  Widget _buildEmptyState(bool isHistory) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(
            isHistory
                ? Icons.history_rounded
                : Icons.assignment_outlined,
            size: 42,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            isHistory
                ? 'ยังไม่มีงานเสร็จสิ้น'
                : 'ไม่มีคำขอที่ตรงกับตัวกรอง',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            isHistory
                ? 'เมื่อพนักงานเปลจบงาน คำขอจะย้ายมาอยู่ที่นี่'
                : 'สร้างคำขอใหม่ หรือเลือกตัวกรองอื่นเพื่อดูรายการ',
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
