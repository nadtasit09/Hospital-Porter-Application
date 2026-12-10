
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
  State<CreateRequestPage> createState() =>
      _CreateRequestPageState();
}

class _CreateRequestPageState
    extends State<CreateRequestPage> {
  final _formKey = GlobalKey<FormState>();

  final _patientController = TextEditingController();
  final _otherPurposeController = TextEditingController();

  String? _buildingId;
  String? _floorId;
  String? _locationId;

  String? _destinationBuildingId;
  String? _destinationFloorId;
  String? _destinationLocationId;

  String? _equipment;
  String? _purpose;

  bool _needsOxygen = false;
  bool _isSubmitting = false;

  static const _otherPurpose = 'อื่น ๆ (ระบุ)';

  static const _purposes = <String>[
    'รับผู้ป่วยเข้ารับบริการ',
    'ส่งตรวจรักษา',
    'ส่งตรวจทางห้องปฏิบัติการ',
    'ส่งตรวจทางรังสีวินิจฉัย',
    'ส่งตรวจเวชศาสตร์นิวเคลียร์',
    'ส่งรับรังสีรักษา',
    'ส่งรับยาเคมีบำบัด',
    'ส่งเข้าห้องผ่าตัด/ทำหัตถการ',
    'รับผู้ป่วยหลังผ่าตัด/หัตถการ',
    'รับผู้ป่วยไว้รักษา (Admit)',
    'ย้ายหอผู้ป่วย/ระหว่างหน่วยงาน',
    'ส่งผู้ป่วยกลับหอผู้ป่วย',
    'จำหน่ายผู้ป่วย (Discharge)',
    _otherPurpose,
  ];

  @override
  void dispose() {
    _patientController.dispose();
    _otherPurposeController.dispose();
    super.dispose();
  }

  void _clearDestination() {
    _destinationBuildingId = null;
    _destinationFloorId = null;
    _destinationLocationId = null;
  }

  // ==========================================
  // เรียงชั้นตามตัวเลข
  // ==========================================

  Map<String, String> _sortFloors(
    Map<String, String> floors,
  ) {
    final entries = floors.entries.toList();

    int floorNumber(String value) {
      final match =
          RegExp(r'-?\d+').firstMatch(value);

      return int.tryParse(match?.group(0) ?? '') ?? 0;
    }

    entries.sort((a, b) {
      final result = floorNumber(a.value)
          .compareTo(floorNumber(b.value));

      if (result != 0) return result;

      return a.value.compareTo(b.value);
    });

    return Map<String, String>.fromEntries(entries);
  }

  // ==========================================
  // ตรวจสอบและสร้างคำขอ
  // ==========================================

  Future<void> _confirmRequest() async {
    if (_isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final pickup = _locationId == null
        ? null
        : HospitalLocations.findById(_locationId!);

    if (pickup == null ||
        pickup.departmentId != widget.user.departmentId ||
        pickup.buildingId != _buildingId ||
        pickup.floorId != _floorId) {
      _showError('กรุณาเลือกจุดรับผู้ป่วยให้ถูกต้อง');
      return;
    }

    final destination = _destinationLocationId == null
        ? null
        : HospitalLocations.findById(
            _destinationLocationId!,
          );

    if (destination == null ||
        destination.buildingId != _destinationBuildingId ||
        destination.floorId != _destinationFloorId) {
      _showError('กรุณาเลือกจุดหมายปลายทาง');
      return;
    }

    if (!HospitalLocations.isValidDestination(
      pickupLocationId: pickup.id,
      destinationLocationId: destination.id,
    )) {
      _showError(
        'จุดหมายปลายทางไม่ถูกต้อง '
        'หรือเป็นจุดเดียวกับต้นทาง',
      );
      return;
    }

    if (_equipment == null || _purpose == null) {
      _showError('กรุณากรอกข้อมูลให้ครบถ้วน');
      return;
    }

    FocusScope.of(context).unfocus();

    final equipment = _equipment!;

    final purpose = _purpose == _otherPurpose
        ? _otherPurposeController.text.trim()
        : _purpose!;

    final note = _patientController.text.trim();
    final needsOxygen = _needsOxygen;

    final description = [
      'วัตถุประสงค์: $purpose',
      if (note.isNotEmpty)
        'ข้อควรระวัง: $note',
    ].join('\n');

    if (description.length > 300) {
      _showError(
        'รายละเอียดทั้งหมดต้องไม่เกิน 300 ตัวอักษร',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (dialogContext) {
          return AlertDialog(
            insetPadding: const EdgeInsets.all(16),
            title: const Text('ยืนยันคำขอเรียกเปล'),

            content: SizedBox(
              width: 480,

              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    _summaryItem(
                      'ผู้เรียกบริการ',
                      widget.user.displayName,
                    ),

                    _summaryItem(
                      'หน่วยงาน',
                      DemoData.departmentName(
                        widget.user.departmentId,
                      ),
                    ),

                    const Divider(height: 24),

                    _buildRouteSummary(
                      pickup,
                      destination,
                    ),

                    const SizedBox(height: 16),

                    _summaryItem(
                      'วัตถุประสงค์',
                      purpose,
                    ),

                    _summaryItem(
                      'อุปกรณ์',
                      equipment,
                    ),

                    _summaryItem(
                      'ออกซิเจน',
                      needsOxygen
                          ? 'ต้องใช้'
                          : 'ไม่ต้องใช้',
                    ),

                    _summaryItem(
                      'ข้อควรระวัง',
                      note.isEmpty
                          ? 'ไม่ได้ระบุ'
                          : note,
                    ),

                    const Divider(),

                    const Text(
                      'คำขอจะถูกบันทึกลงฐานข้อมูลออนไลน์ '
                      'และส่งไปยังพนักงานเปล',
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

      final currentUser =
          AuthService.instance.currentUser;

      if (currentUser == null ||
          currentUser.id != widget.user.id ||
          !currentUser.isRequester ||
          !currentUser.isActive) {
        throw StateError(
          'กรุณาเข้าสู่ระบบใหม่ก่อนสร้างคำขอ',
        );
      }

      final request =
          await RequestRepository.instance.createRequest(
        requester: currentUser,
        pickupLocationId: pickup.id,
        destinationLocationId: destination.id,
        equipment: equipment,
        needsOxygen: needsOxygen,
        patientDescription: description,
      );

      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'บันทึกคำขอ ${request.id} สำเร็จ',
            ),
          ),
        );

    } on StateError catch (error) {
      _showError(error.message);

    } on ArgumentError catch (_) {
      _showError(
        'ข้อมูลไม่ถูกต้อง กรุณาตรวจสอบอีกครั้ง',
      );

    } catch (error) {
      debugPrint('Create Request Error: $error');

      _showError(
        'บันทึกคำขอไม่สำเร็จ กรุณาลองอีกครั้ง',
      );

    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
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
          backgroundColor:
              Theme.of(context).colorScheme.error,
        ),
      );
  }

  // ==========================================
  // หน้าหลัก
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final hasLocations =
        HospitalLocations.forDepartment(
      widget.user.departmentId,
    ).isNotEmpty;

    final pickup = _locationId == null
        ? null
        : HospitalLocations.findById(_locationId!);

    final destination = _destinationLocationId == null
        ? null
        : HospitalLocations.findById(
            _destinationLocationId!,
          );

    return Scaffold(
      resizeToAvoidBottomInset: true,

      appBar: const PorterAppBar(
        title: 'สร้างคำขอเรียกเปล',
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,

              padding: EdgeInsets.all(
                constraints.maxWidth < 600
                    ? 16
                    : 28,
              ),

              child: Align(
                alignment: Alignment.topCenter,

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1000,
                  ),

                  child: Form(
                    key: _formKey,

                    autovalidateMode:
                        AutovalidateMode.onUserInteraction,

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [
                        Text(
                          'สร้างคำขอเคลื่อนย้ายผู้ป่วย',
                          style: theme.textTheme.headlineSmall,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'ระบุจุดรับ จุดส่ง '
                          'และข้อมูลที่จำเป็นในการเคลื่อนย้าย',
                          style: theme.textTheme.bodyMedium,
                        ),

                        const SizedBox(height: 24),

                        _buildRequesterProfile(),

                        const SizedBox(height: 20),

                        _section(
                          number: '01',
                          title: 'จุดรับผู้ป่วย',
                          icon: Icons.location_on_outlined,

                          child: hasLocations
                              ? _buildPickupFields()
                              : const Text(
                                  'ยังไม่มีข้อมูลจุดบริการ'
                                  'ของหน่วยงานนี้',
                                ),
                        ),

                        const SizedBox(height: 20),

                        _section(
                          number: '02',
                          title: 'จุดหมายปลายทาง',
                          icon: Icons.flag_outlined,
                          child: _buildDestinationFields(),
                        ),

                        if (pickup != null &&
                            destination != null) ...[
                          const SizedBox(height: 20),

                          _buildRouteSummary(
                            pickup,
                            destination,
                          ),
                        ],

                        const SizedBox(height: 20),

                        _section(
                          number: '03',
                          title: 'วัตถุประสงค์ในการเคลื่อนย้าย',
                          icon: Icons.assignment_outlined,
                          child: _buildPurposeSection(),
                        ),

                        const SizedBox(height: 20),

                        _section(
                          number: '04',
                          title: 'อุปกรณ์ที่ต้องเตรียม',
                          icon: Icons.accessible_rounded,
                          child: _buildEquipmentSection(),
                        ),

                        const SizedBox(height: 20),

                        _section(
                          number: '05',
                          title: 'ข้อมูลเพิ่มเติม',
                          icon: Icons.info_outline,
                          child: _buildPatientSection(),
                        ),

                        const SizedBox(height: 24),

                        _buildActions(hasLocations),

                        const SizedBox(height: 16),

                        Text(
                          'ระบบทดสอบ • '
                          'กรุณาไม่ใช้ข้อมูลผู้ป่วยจริง',

                          textAlign: TextAlign.center,

                          style: theme.textTheme.bodySmall,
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

  // ==========================================
  // ข้อมูลผู้เรียก
  // ==========================================

  Widget _buildRequesterProfile() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: colors.primary,

            child: Icon(
              Icons.person_outline_rounded,
              color: colors.onPrimary,
              size: 28,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'ผู้เรียกบริการ',
                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 6),

                Text(
                  widget.user.displayName,
                  style: theme.textTheme.titleMedium,
                ),

                const SizedBox(height: 4),

                Text(
                  DemoData.departmentName(
                    widget.user.departmentId,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'รหัสผู้ใช้: ${widget.user.username}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // จุดรับผู้ป่วย
  // ==========================================

  Widget _buildPickupFields() {
    final departmentId = widget.user.departmentId;

    final buildings =
        HospitalLocations.buildingsForDepartment(
      departmentId,
    );

    final floors = _buildingId == null
        ? <String, String>{}
        : _sortFloors(
            HospitalLocations.floorsForBuilding(
              departmentId: departmentId,
              buildingId: _buildingId!,
            ),
          );

    final points =
        _buildingId == null || _floorId == null

            ? <HospitalLocation>[]

            : HospitalLocations.pointsForFloor(
                departmentId: departmentId,
                buildingId: _buildingId!,
                floorId: _floorId!,
              );

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [
        Text(
          'เลือกจุดรับผู้ป่วยภายในหน่วยงานของคุณ',
          style: Theme.of(context).textTheme.bodySmall,
        ),

        const SizedBox(height: 16),

        _responsiveFields([
          _buildDropdown(
            key: const ValueKey('pickup-building'),
            label: 'อาคารต้นทาง',
            hint: 'เลือกอาคารต้นทาง',
            icon: Icons.apartment_rounded,
            value: _buildingId,
            options: buildings,
            enabled: !_isSubmitting,

            onChanged: (value) {
              if (_buildingId == value) return;

              setState(() {
                _buildingId = value;
                _floorId = null;
                _locationId = null;

                _clearDestination();
              });
            },
          ),

          _buildDropdown(
            key: ValueKey(
              'pickup-floor-$_buildingId',
            ),

            label: 'ชั้นต้นทาง',

            hint: _buildingId == null
                ? 'กรุณาเลือกอาคารก่อน'
                : 'เลือกหมายเลขชั้น',

            icon: Icons.layers_outlined,
            value: _floorId,
            options: floors,

            enabled:
                !_isSubmitting && _buildingId != null,

            onChanged: (value) {
              if (_floorId == value) return;

              setState(() {
                _floorId = value;
                _locationId = null;

                _clearDestination();
              });
            },
          ),
        ]),

        const SizedBox(height: 16),

        _buildDropdown(
          key: ValueKey(
            'pickup-point-$_buildingId-$_floorId',
          ),

          label: 'จุดรับผู้ป่วย',

          hint: _floorId == null
              ? 'กรุณาเลือกชั้นก่อน'
              : 'เลือกจุดรับผู้ป่วย',

          icon: Icons.location_on_outlined,

          value: _locationId,

          options: {
            for (final point in points)
              point.id: point.servicePointName,
          },

          enabled:
              !_isSubmitting && _floorId != null,

          onChanged: (value) {
            if (_locationId == value) return;

            setState(() {
              _locationId = value;

              _clearDestination();
            });
          },
        ),

        if (_buildingId != null &&
            floors.isNotEmpty) ...[
          const SizedBox(height: 12),

          Text(
            'ชั้นที่เลือกได้: '
            '${floors.values.join(', ')}',

            style:
                Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  // ==========================================
  // จุดหมายปลายทาง
  // ==========================================

  Widget _buildDestinationFields() {
    final theme = Theme.of(context);

    final canSelect = _locationId != null;

    final buildings = !canSelect
        ? <String, String>{}
        : HospitalLocations.destinationBuildings(
            excludeLocationId: _locationId,
          );

    final floors =
        !canSelect || _destinationBuildingId == null

            ? <String, String>{}

            : _sortFloors(
                HospitalLocations.destinationFloors(
                  buildingId: _destinationBuildingId!,
                  excludeLocationId: _locationId,
                ),
              );

    final points = !canSelect ||
            _destinationBuildingId == null ||
            _destinationFloorId == null

        ? <HospitalLocation>[]

        : HospitalLocations.destinationPoints(
            buildingId: _destinationBuildingId!,
            floorId: _destinationFloorId!,
            excludeLocationId: _locationId,
          );

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [
        Text(
          'เลือกจุดส่งผู้ป่วย '
          'สามารถเลือกข้ามหน่วยงานได้',

          style: theme.textTheme.bodySmall,
        ),

        if (!canSelect) ...[
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),

            child: const Row(
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'กรุณาเลือกจุดรับผู้ป่วยก่อน',
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        _responsiveFields([
          _buildDropdown(
            key: ValueKey(
              'destination-building-$_locationId',
            ),

            label: 'อาคารปลายทาง',

            hint: 'เลือกอาคารปลายทาง',

            icon: Icons.apartment_rounded,

            value: _destinationBuildingId,

            options: buildings,

            enabled: !_isSubmitting && canSelect,

            onChanged: (value) {
              if (_destinationBuildingId == value) {
                return;
              }

              setState(() {
                _destinationBuildingId = value;
                _destinationFloorId = null;
                _destinationLocationId = null;
              });
            },
          ),

          _buildDropdown(
            key: ValueKey(
              'destination-floor-'
              '$_locationId-'
              '$_destinationBuildingId',
            ),

            label: 'ชั้นปลายทาง',

            hint: _destinationBuildingId == null
                ? 'กรุณาเลือกอาคารก่อน'
                : 'เลือกหมายเลขชั้น',

            icon: Icons.layers_outlined,

            value: _destinationFloorId,

            options: floors,

            enabled: !_isSubmitting &&
                canSelect &&
                _destinationBuildingId != null,

            onChanged: (value) {
              if (_destinationFloorId == value) {
                return;
              }

              setState(() {
                _destinationFloorId = value;
                _destinationLocationId = null;
              });
            },
          ),
        ]),

        const SizedBox(height: 16),

        _buildDropdown(
          key: ValueKey(
            'destination-point-'
            '$_locationId-'
            '$_destinationBuildingId-'
            '$_destinationFloorId',
          ),

          label: 'จุดส่งผู้ป่วย',

          hint: _destinationFloorId == null
              ? 'กรุณาเลือกชั้นก่อน'
              : 'เลือกจุดส่งผู้ป่วย',

          icon: Icons.flag_outlined,

          value: _destinationLocationId,

          options: {
            for (final point in points)
              point.id:
                  '${point.servicePointName}\n'
                  '${DemoData.departmentName(point.departmentId)}',
          },

          enabled: !_isSubmitting &&
              canSelect &&
              _destinationFloorId != null,

          onChanged: (value) {
            setState(() {
              _destinationLocationId = value;
            });
          },
        ),

        if (_destinationBuildingId != null &&
            floors.isNotEmpty) ...[
          const SizedBox(height: 12),

          Text(
            'ชั้นที่เลือกได้: '
            '${floors.values.join(', ')}',

            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  // ==========================================
  // Dropdown แบบใหม่
  // ใช้หน้าต่างเลือกรายการ
  // ไม่ตัดข้อความและรองรับรายการยาว
  // ==========================================

  Widget _buildDropdown({
    required Key key,
    required String label,
    required String hint,
    required IconData icon,
    required String? value,
    required Map<String, String> options,
    required bool enabled,
    required ValueChanged<String?> onChanged,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final canOpen = enabled && options.isNotEmpty;

    final validValue =
        options.containsKey(value) ? value : null;

    return FormField<String>(
      key: key,

      initialValue: validValue,

      enabled: enabled,

      validator: (_) {
        if (value == null ||
            !options.containsKey(value)) {
          return 'กรุณาเลือก$label';
        }

        return null;
      },

      builder: (field) {
        final selectedText = validValue == null
            ? null
            : options[validValue];

        final displayHint =
            enabled && options.isEmpty
                ? 'ไม่มีตัวเลือกในรายการ'
                : hint;

        return Material(
          color: Colors.transparent,

          borderRadius: BorderRadius.circular(14),

          child: InkWell(
            borderRadius: BorderRadius.circular(14),

            onTap: !canOpen

                ? null

                : () async {
                    FocusScope.of(context).unfocus();

                    final selected = await _showOptions(
                      label: label,
                      icon: icon,
                      options: options,
                      selectedValue: validValue,
                    );

                    if (!mounted ||
                        !field.mounted ||
                        selected == null) {
                      return;
                    }

                    field.didChange(selected);

                    onChanged(selected);
                  },

            child: InputDecorator(
              isEmpty: selectedText == null,

              decoration: InputDecoration(
                enabled: canOpen,

                labelText: label,

                floatingLabelBehavior:
                    FloatingLabelBehavior.always,

                prefixIcon: Icon(
                  icon,

                  color: canOpen
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),

                suffixIcon: Icon(
                  canOpen
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.remove_rounded,
                ),

                helperText: enabled
                    ? '${options.length} ตัวเลือก'
                    : null,

                helperMaxLines: 2,

                errorText: field.errorText,

                errorMaxLines: 2,

                contentPadding:
                    const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),

                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),

              child: Text(
                selectedText ?? displayHint,

                // ไม่จำกัดจำนวนบรรทัด
                // ไม่ใช้ ellipsis

                softWrap: true,

                style: theme.textTheme.bodyLarge?.copyWith(
                  color: selectedText != null
                      ? colors.onSurface
                      : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // หน้าต่างรายการเลือก
  // ==========================================

  Future<String?> _showOptions({
    required String label,
    required IconData icon,
    required Map<String, String> options,
    required String? selectedValue,
  }) {
    return showDialog<String>(
      context: context,

      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colors = theme.colorScheme;
        final entries = options.entries.toList();

        return AlertDialog(
          insetPadding: const EdgeInsets.all(16),

          title: Row(
            children: [
              Icon(icon, color: colors.primary),

              const SizedBox(width: 12),

              Expanded(
                child: Text('เลือก$label'),
              ),
            ],
          ),

          content: SizedBox(
            width: 480,

            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                Text(
                  'ทั้งหมด ${entries.length} ตัวเลือก',

                  style: theme.textTheme.bodySmall,
                ),

                const SizedBox(height: 12),

                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 420,
                    ),

                    child: ListView.separated(
                      primary: false,
                      shrinkWrap: true,

                      itemCount: entries.length,

                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 8),

                      itemBuilder: (context, index) {
                        final entry = entries[index];

                        final selected =
                            entry.key == selectedValue;

                        return Material(
                          color: selected

                              ? colors.primaryContainer

                              : colors.surfaceContainerLow,

                          borderRadius:
                              BorderRadius.circular(12),

                          clipBehavior: Clip.antiAlias,

                          child: InkWell(
                            onTap: () {
                              Navigator.of(dialogContext)
                                  .pop(entry.key);
                            },

                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(
                                minHeight: 58,
                              ),

                              child: Padding(
                                padding:
                                    const EdgeInsets.all(16),

                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entry.value,

                                        softWrap: true,

                                        style: theme
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    Icon(
                                      selected

                                          ? Icons
                                              .check_circle_rounded

                                          : Icons
                                              .radio_button_unchecked,

                                      color: selected
                                          ? colors.primary
                                          : colors.outline,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },

              child: const Text('ปิด'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // วัตถุประสงค์
  // ==========================================

  Widget _buildPurposeSection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [
        _buildDropdown(
          key: const ValueKey('purpose'),

          label: 'วัตถุประสงค์',

          hint: 'เลือกเหตุผลในการเรียกเปล',

          icon: Icons.assignment_outlined,

          value: _purpose,

          options: {
            for (final purpose in _purposes)
              purpose: purpose,
          },

          enabled: !_isSubmitting,

          onChanged: (value) {
            setState(() {
              _purpose = value;

              if (value != _otherPurpose) {
                _otherPurposeController.clear();
              }
            });
          },
        ),

        if (_purpose == _otherPurpose) ...[
          const SizedBox(height: 16),

          TextFormField(
            controller: _otherPurposeController,

            enabled: !_isSubmitting,

            maxLength: 80,

            decoration: const InputDecoration(
              labelText: 'ระบุวัตถุประสงค์อื่น ๆ',
              hintText: 'กรุณาระบุเหตุผล',
              prefixIcon: Icon(Icons.edit_outlined),
            ),

            validator: (value) {
              if (value == null ||
                  value.trim().isEmpty) {
                return 'กรุณาระบุวัตถุประสงค์';
              }

              return null;
            },
          ),
        ],
      ],
    );
  }

  // ==========================================
  // อุปกรณ์
  // ==========================================

  Widget _buildEquipmentSection() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [
        Text(
          'ประเภทอุปกรณ์เคลื่อนย้าย',

          style: theme.textTheme.titleSmall,
        ),

        const SizedBox(height: 14),

        FormField<String>(
          initialValue: _equipment,

          validator: (_) {
            if (_equipment == null) {
              return 'กรุณาเลือกอุปกรณ์';
            }

            return null;
          },

          builder: (field) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                _responsiveFields([
                  _equipmentCard(
                    title: 'รถเข็นนั่ง',

                    subtitle: 'สำหรับผู้ป่วยที่นั่งได้',

                    icon: Icons.accessible_rounded,

                    onTap: () {
                      setState(() {
                        _equipment = 'รถเข็นนั่ง';
                      });

                      field.didChange(_equipment);
                    },
                  ),

                  _equipmentCard(
                    title: 'รถเข็นนอน',

                    subtitle: 'เปลนอนสำหรับเคลื่อนย้าย',

                    icon: Icons.bed_outlined,

                    onTap: () {
                      setState(() {
                        _equipment = 'รถเข็นนอน';
                      });

                      field.didChange(_equipment);
                    },
                  ),
                ]),

                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 8,
                      left: 12,
                    ),

                    child: Text(
                      field.errorText!,

                      style: TextStyle(
                        color: colors.error,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),

        const SizedBox(height: 20),

        Material(
          color: colors.surfaceContainerLow,

          borderRadius: BorderRadius.circular(16),

          clipBehavior: Clip.antiAlias,

          child: SwitchListTile(
            value: _needsOxygen,

            secondary: Icon(
              Icons.air_rounded,

              color: colors.primary,
            ),

            title: const Text('ต้องใช้ออกซิเจน'),

            subtitle: Text(
              _needsOxygen

                  ? 'แจ้งให้เตรียมอุปกรณ์ออกซิเจน'

                  : 'ไม่ได้ขออุปกรณ์ออกซิเจน',
            ),

            onChanged: _isSubmitting

                ? null

                : (value) {
                    setState(() {
                      _needsOxygen = value;
                    });
                  },
          ),
        ),
      ],
    );
  }

  Widget _equipmentCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final selected = _equipment == title;

    return Material(
      color: selected
          ? colors.primaryContainer
          : colors.surface,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),

        side: BorderSide(
          color: selected
              ? colors.primary
              : colors.outlineVariant,

          width: selected ? 2 : 1,
        ),
      ),

      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: _isSubmitting ? null : onTap,

        child: Padding(
          padding: const EdgeInsets.all(18),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 40,
                    color: colors.primary,
                  ),

                  const Spacer(),

                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,

                    color: selected
                        ? colors.primary
                        : colors.outline,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                title,
                style: theme.textTheme.titleMedium,
              ),

              const SizedBox(height: 6),

              Text(
                subtitle,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // ข้อมูลเพิ่มเติม
  // ==========================================

  Widget _buildPatientSection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [
        TextFormField(
          controller: _patientController,

          enabled: !_isSubmitting,

          minLines: 3,

          maxLines: 5,

          maxLength: 180,

          scrollPadding: const EdgeInsets.all(32),

          decoration: const InputDecoration(
            labelText: 'สภาพผู้ป่วย / ข้อควรระวัง',

            hintText:
                'เช่น ต้องช่วยพยุง มีสายน้ำเกลือ '
                'หรือมีข้อจำกัดในการเคลื่อนไหว',

            alignLabelWithHint: true,
          ),
        ),

        Text(
          'ระบุเฉพาะข้อมูลที่จำเป็น '
          'หากไม่มีสามารถเว้นว่างได้',

          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  // ==========================================
  // สรุปเส้นทาง
  // ==========================================

  Widget _buildRouteSummary(
    HospitalLocation pickup,
    HospitalLocation destination,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: colors.primaryContainer,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.route_rounded,
                color: colors.primary,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  'สรุปเส้นทางการเคลื่อนย้าย',

                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _routePoint(
            Icons.radio_button_checked,
            'ต้นทาง • จุดรับผู้ป่วย',
            pickup,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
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
            destination,
          ),
        ],
      ),
    );
  }

  Widget _routePoint(
    IconData icon,
    String label,
    HospitalLocation location,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Icon(icon, color: colors.primary),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                label,

                style: theme.textTheme.labelLarge,
              ),

              const SizedBox(height: 6),

              Text(
                '${location.buildingName}'
                ' • ${location.floorName}',

                style: theme.textTheme.titleMedium,
              ),

              const SizedBox(height: 4),

              Text(
                location.servicePointName,
                softWrap: true,
              ),

              const SizedBox(height: 4),

              Text(
                DemoData.departmentName(
                  location.departmentId,
                ),

                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // Responsive Layout
  // ==========================================

  Widget _responsiveFields(
    List<Widget> children,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText =
            MediaQuery.textScalerOf(context)
                    .scale(1) >
                1.3;

        final columns =
            constraints.maxWidth >= 640 && !largeText
                ? 2
                : 1;

        final width =
            (constraints.maxWidth -
                    (columns - 1) * 16) /
                columns;

        return Wrap(
          spacing: 16,

          runSpacing: 16,

          children: [
            for (var i = 0; i < children.length; i++)
              SizedBox(
                key: ValueKey('field-$i'),

                width: width,

                child: children[i],
              ),
          ],
        );
      },
    );
  }

  // ==========================================
  // Section Card
  // ==========================================

  Widget _section({
    required String number,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),

        side: BorderSide(
          color: colors.outlineVariant,
        ),
      ),

      clipBehavior: Clip.antiAlias,

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),

                  decoration: BoxDecoration(
                    color: colors.primaryContainer,

                    borderRadius:
                        BorderRadius.circular(12),
                  ),

                  child: Icon(
                    icon,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Text(
                    '$number • $title',

                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            child,
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ปุ่มยืนยันและกลับ
  // ==========================================

  Widget _buildActions(bool hasLocations) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal =
            constraints.maxWidth >= 640 &&
            MediaQuery.textScalerOf(context)
                    .scale(1) <=
                1.3;

        final confirmButton = FilledButton.icon(
          onPressed: _isSubmitting || !hasLocations
              ? null
              : _confirmRequest,

          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 56),
          ),

          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,

                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(
                  Icons.check_circle_outline_rounded,
                ),

          label: Text(
            _isSubmitting
                ? 'กำลังดำเนินการ…'
                : 'ตรวจสอบและยืนยันคำขอ',

            textAlign: TextAlign.center,
          ),
        );

        final backButton = OutlinedButton.icon(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(),

          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 56),
          ),

          icon: const Icon(Icons.arrow_back_rounded),

          label: const Text('กลับหน้าหลัก'),
        );

        if (horizontal) {
          return Row(
            children: [
              Expanded(child: backButton),

              const SizedBox(width: 16),

              Expanded(
                flex: 2,
                child: confirmButton,
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            confirmButton,

            const SizedBox(height: 12),

            backButton,
          ],
        );
      },
    );
  }

  // ==========================================
  // รายละเอียดหน้าต่างยืนยัน
  // ==========================================

  Widget _summaryItem(
    String label,
    String value,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),

          const SizedBox(height: 5),

          Text(
            value,
            style: theme.textTheme.bodyLarge,
            softWrap: true,
          ),
        ],
      ),
    );
  }
}
