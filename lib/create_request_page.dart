import 'package:flutter/material.dart';

import 'app_models.dart';
import 'app_widgets.dart';
import 'auth_service.dart';
import 'demo_data.dart';
import 'hospital_locations.dart';
import 'request_repository.dart';

class CreateRequestPage extends StatefulWidget {
  final AppUser user;

  const CreateRequestPage({
    super.key,
    required this.user,
  });

  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _patientController = TextEditingController();

  String? _buildingId;
  String? _floorId;
  String? _locationId;
  String? _equipment;

  bool _needsOxygen = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _patientController.dispose();
    super.dispose();
  }

  Future<void> _confirmRequest() async {
    if (_isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final location = _locationId == null
        ? null
        : HospitalLocations.findById(_locationId!);

    if (location == null ||
        location.departmentId != widget.user.departmentId ||
        location.buildingId != _buildingId ||
        location.floorId != _floorId) {
      _showError('กรุณาเลือกสถานที่ให้ถูกต้อง');
      return;
    }

    FocusScope.of(context).unfocus();

    final equipment = _equipment!;
    final description = _patientController.text.trim();
    final needsOxygen = _needsOxygen;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            insetPadding: const EdgeInsets.all(16),
            title: const Text('ยืนยันคำขอเรียกเปล'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SummaryItem(
                      label: 'ผู้เรียก',
                      value: widget.user.displayName,
                    ),
                    _SummaryItem(
                      label: 'แผนก',
                      value: DemoData.departmentName(
                        widget.user.departmentId,
                      ),
                    ),
                    _SummaryItem(
                      label: 'จุดรับผู้ป่วย',
                      value: location.displayLabel,
                    ),
                    _SummaryItem(
                      label: 'อุปกรณ์',
                      value: equipment,
                    ),
                    _SummaryItem(
                      label: 'ออกซิเจน',
                      value: needsOxygen ? 'ต้องใช้' : 'ไม่ต้องใช้',
                    ),
                    _SummaryItem(
                      label: 'ลักษณะผู้ป่วย',
                      value: description,
                    ),
                    const Text(
                      'ข้อมูลสมมติ เก็บในแอปนี้ '
                      'ยังไม่ซิงก์ข้ามเครื่อง',
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(false);
                },
                child: const Text('กลับไปแก้ไข'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('ยืนยันคำขอ'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      final currentUser = AuthService.instance.currentUser;

      if (currentUser == null || currentUser.id != widget.user.id) {
        throw StateError('กรุณาเข้าสู่ระบบใหม่ก่อนสร้างคำขอ');
      }

      // ส่งรหัสสถานที่ให้ตรงกับ repository ล่าสุด
      final request = RequestRepository.instance.createRequest(
        requester: currentUser,
        pickupLocationId: location.id,
        equipment: equipment,
        needsOxygen: needsOxygen,
        patientDescription: description,
      );

      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('บันทึกคำขอ ${request.id} แล้ว'),
          ),
        );
    } on StateError catch (error) {
      _showError(error.message);
    } on ArgumentError catch (_) {
      _showError('ข้อมูลไม่ถูกต้อง กรุณาตรวจสอบอีกครั้ง');
    } catch (_) {
      _showError('บันทึกคำขอไม่สำเร็จ กรุณาลองอีกครั้ง');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final hasLocations = HospitalLocations.forDepartment(
      widget.user.departmentId,
    ).isNotEmpty;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: const PorterAppBar(
        title: 'สร้างคำขอเรียกเปล',
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final padding =
                constraints.maxWidth < 600 ? 16.0 : 28.0;

            return SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(padding),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Form(
                    key: _formKey,
                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'เตรียมข้อมูลก่อนเรียกบริการ',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ใช้ข้อมูลผู้ป่วยและสถานที่สมมติเท่านั้น',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),

                        _section(
                          title: 'ผู้เรียกบริการ',
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.user.displayName,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                DemoData.departmentName(
                                  widget.user.departmentId,
                                ),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        _section(
                          title: '01 • จุดรับผู้ป่วย',
                          child: hasLocations
                              ? _buildLocationFields()
                              : const Text(
                                  'ยังไม่มีจุดบริการของแผนกนี้ '
                                  'ต้องเพิ่มข้อมูลสถานที่ก่อน',
                                ),
                        ),
                        const SizedBox(height: 20),

                        _section(
                          title: '02 • อุปกรณ์ที่ต้องเตรียม',
                          child: _buildEquipmentSection(),
                        ),
                        const SizedBox(height: 20),

                        _section(
                          title: '03 • ลักษณะผู้ป่วย',
                          child: TextFormField(
                            controller: _patientController,
                            enabled: !_isSubmitting,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 300,
                            scrollPadding: const EdgeInsets.all(32),
                            decoration: const InputDecoration(
                              labelText: 'รายละเอียดการเคลื่อนย้าย',
                              hintText:
                                  'เช่น ผู้ป่วยสมมตินั่งได้ '
                                  'ต้องช่วยพยุงขณะขึ้นรถเข็น',
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'กรุณาระบุลักษณะผู้ป่วย';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 24),

                        _buildActions(hasLocations),
                        const SizedBox(height: 16),
                        Text(
                          'ข้อมูลที่ยังไม่ได้ยืนยันจะไม่ถูกบันทึก',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLocationFields() {
    final departmentId = widget.user.departmentId;

    final buildings = HospitalLocations.buildingsForDepartment(
      departmentId,
    );

    final floors = _buildingId == null
        ? <String, String>{}
        : HospitalLocations.floorsForBuilding(
            departmentId: departmentId,
            buildingId: _buildingId!,
          );

    final points = _buildingId == null || _floorId == null
        ? <HospitalLocation>[]
        : HospitalLocations.pointsForFloor(
            departmentId: departmentId,
            buildingId: _buildingId!,
            floorId: _floorId!,
          );

    return _responsiveFields(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _buildingId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'อาคาร',
          ),
          items: buildings.entries.map((entry) {
            return DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value),
            );
          }).toList(),
          onChanged: _isSubmitting
              ? null
              : (value) {
                  setState(() {
                    _buildingId = value;
                    _floorId = null;
                    _locationId = null;
                  });
                },
          validator: (value) {
            return value == null ? 'กรุณาเลือกอาคาร' : null;
          },
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('floor-$_buildingId'),
          initialValue: _floorId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'ชั้น',
            helperText: 'เลือกอาคารก่อน',
          ),
          items: floors.entries.map((entry) {
            return DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value),
            );
          }).toList(),
          onChanged: _isSubmitting || _buildingId == null
              ? null
              : (value) {
                  setState(() {
                    _floorId = value;
                    _locationId = null;
                  });
                },
          validator: (value) {
            return value == null ? 'กรุณาเลือกชั้น' : null;
          },
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('point-$_buildingId-$_floorId'),
          initialValue: _locationId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'จุดบริการ',
            helperText: 'เลือกชั้นก่อน',
          ),
          items: points.map((point) {
            return DropdownMenuItem(
              value: point.id,
              child: Text(point.servicePointName),
            );
          }).toList(),
          onChanged: _isSubmitting || _floorId == null
              ? null
              : (value) {
                  setState(() {
                    _locationId = value;
                  });
                },
          validator: (value) {
            return value == null ? 'กรุณาเลือกจุดบริการ' : null;
          },
        ),
      ],
    );
  }

  Widget _buildEquipmentSection() {
    final theme = Theme.of(context);

    return _responsiveFields(
      maxColumns: 2,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _equipment,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'ประเภทอุปกรณ์',
          ),
          items: const [
            DropdownMenuItem(
              value: 'รถเข็นนั่ง',
              child: Text('รถเข็นนั่ง'),
            ),
            DropdownMenuItem(
              value: 'รถเข็นนอน',
              child: Text('รถเข็นนอน'),
            ),
          ],
          onChanged: _isSubmitting
              ? null
              : (value) {
                  setState(() {
                    _equipment = value;
                  });
                },
          validator: (value) {
            return value == null ? 'กรุณาเลือกอุปกรณ์' : null;
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ต้องใช้ออกซิเจน',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: _needsOxygen,
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          setState(() {
                            _needsOxygen = value;
                          });
                        },
                ),
              ],
            ),
            Text(
              _needsOxygen
                  ? 'แจ้งให้เตรียมอุปกรณ์ออกซิเจน'
                  : 'ไม่ได้ขออุปกรณ์ออกซิเจน',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ],
    );
  }

  Widget _responsiveFields({
    required List<Widget> children,
    int maxColumns = 3,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText =
            MediaQuery.textScalerOf(context).scale(1) > 1.3;

        int columns = 1;

        if (!largeText) {
          if (constraints.maxWidth >= 860 && maxColumns >= 3) {
            columns = 3;
          } else if (constraints.maxWidth >= 600 &&
              maxColumns >= 2) {
            columns = 2;
          }
        }

        final width =
            (constraints.maxWidth - (columns - 1) * 16) / columns;

        return Wrap(
          spacing: 16,
          runSpacing: 20,
          children: [
            for (var index = 0; index < children.length; index++)
              SizedBox(
                key: ValueKey('field-$index'),
                width: width,
                child: children[index],
              ),
          ],
        );
      },
    );
  }

  Widget _section({
    required String title,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildActions(bool hasLocations) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText =
            MediaQuery.textScalerOf(context).scale(1) > 1.3;

        final horizontal =
            constraints.maxWidth >= 640 && !largeText;

        final confirmButton = FilledButton(
          onPressed: _isSubmitting || !hasLocations
              ? null
              : _confirmRequest,
          child: Text(
            _isSubmitting
                ? 'กำลังดำเนินการ…'
                : 'ตรวจสอบและยืนยันคำขอ',
            textAlign: TextAlign.center,
          ),
        );

        final backButton = OutlinedButton(
          onPressed: _isSubmitting
              ? null
              : () {
                  Navigator.of(context).pop();
                },
          child: const Text('กลับหน้าหลัก'),
        );

        if (horizontal) {
          return Row(
            children: [
              Expanded(child: backButton),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: confirmButton),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            confirmButton,
            const SizedBox(height: 12),
            backButton,
          ],
        );
      },
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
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
}