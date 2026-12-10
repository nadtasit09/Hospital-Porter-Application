import 'package:flutter/material.dart';

import 'app_widgets.dart';
import 'demo_data.dart';
import 'request_repository.dart';

enum _PorterFilter {
  all,
  available,
  busy,
}

class PorterStatusPage extends StatefulWidget {
  const PorterStatusPage({super.key});

  @override
  State<PorterStatusPage> createState() => _PorterStatusPageState();
}

class _PorterStatusPageState extends State<PorterStatusPage> {
  _PorterFilter _filter = _PorterFilter.all;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final repository = RequestRepository.instance;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const PorterAppBar(
        title: 'สถานะพนักงานเปล',
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: repository,
          builder: (context, child) {
            final porters = DemoData.users
                .where(
                  (user) => user.isPorter && user.isActive,
                )
                .toList();

            final availableCount = porters
                .where(
                  (user) =>
                      repository.jobsForPorter(user.id).isEmpty,
                )
                .length;

            final busyCount = porters.length - availableCount;
            final query = _search.trim().toLowerCase();

            final visiblePorters = porters.where((user) {
              final busy =
                  repository.jobsForPorter(user.id).isNotEmpty;

              final matchesSearch =
                  user.displayName.toLowerCase().contains(query) ||
                      user.username.toLowerCase().contains(query);

              final bool matchesFilter;

              switch (_filter) {
                case _PorterFilter.all:
                  matchesFilter = true;
                  break;
                case _PorterFilter.available:
                  matchesFilter = !busy;
                  break;
                case _PorterFilter.busy:
                  matchesFilter = busy;
                  break;
              }

              return matchesSearch && matchesFilter;
            }).toList();

            return LayoutBuilder(
              builder: (context, constraints) {
                final padding =
                    constraints.maxWidth < 600 ? 16.0 : 28.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(padding),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: 1000),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ตรวจความพร้อมของทีมเปล',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'ว่าง $availableCount คน'
                            ' • ปฏิบัติหน้าที่ $busyCount คน',
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'สถานะคำนวณจากงานที่รับไว้ในแอป '
                            'ไม่ได้หมายถึงออนไลน์หรืออยู่ในเวร',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),

                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'ค้นหาพนักงานเปล',
                              hintText: 'ชื่อหรือรหัสผู้ใช้',
                              prefixIcon:
                                  Icon(Icons.search_rounded),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _search = value;
                              });
                            },
                          ),
                          const SizedBox(height: 16),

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
                                'ปฏิบัติหน้าที่',
                                _PorterFilter.busy,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          if (visiblePorters.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(28),
                              decoration: _cardDecoration(),
                              child: Text(
                                'ไม่พบพนักงานเปลที่ตรงกับการค้นหา',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge,
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, cardConstraints) {
                                final largeText =
                                    MediaQuery.textScalerOf(context)
                                            .scale(1) >
                                        1.3;

                                final twoColumns =
                                    cardConstraints.maxWidth >=
                                            760 &&
                                        !largeText;

                                final width = twoColumns
                                    ? (cardConstraints.maxWidth -
                                            16) /
                                        2
                                    : cardConstraints.maxWidth;

                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children:
                                      visiblePorters.map((user) {
                                    final activeCount = repository
                                        .jobsForPorter(user.id)
                                        .length;

                                    return SizedBox(
                                      width: width,
                                      child: _porterCard(
                                        name: user.displayName,
                                        username: user.username,
                                        department:
                                            DemoData.departmentName(
                                          user.departmentId,
                                        ),
                                        activeCount: activeCount,
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),

                          const SizedBox(height: 24),
                          Text(
                            'ข้อมูลบุคลากรสมมติ '
                            '• ยังไม่ซิงก์ข้อมูลข้ามเครื่อง',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _filterChip(String label, _PorterFilter value) {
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

  Widget _porterCard({
    required String name,
    required String username,
    required String department,
    required int activeCount,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isBusy = activeCount > 0;

    // สีตามกระดาษ
    final statusColor = isBusy
        ? const Color(0xFF146C2E)
        : const Color(0xFFB3261E);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.badge_outlined,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      username,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            department,
            style: theme.textTheme.bodyMedium,
          ),
          const Divider(height: 28),
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 12,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBusy ? 'กำลังปฏิบัติหน้าที่' : 'ว่าง',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isBusy
                ? 'มีงานที่รับผิดชอบ $activeCount รายการ'
                : 'ไม่มีงานที่กำลังรับผิดชอบในระบบ',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }
}