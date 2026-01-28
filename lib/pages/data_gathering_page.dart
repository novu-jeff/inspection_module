// lib/pages/data_gathering_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/meter_info.dart';
import '../services/db_helper.dart';
import '../services/geolocation_service.dart';
import '../services/image_service.dart';
import '../pages/scan_page.dart';
import '../services/session.dart';
import 'package:flutter/services.dart';

class DataGatheringPage extends StatefulWidget {
  @override
  State<DataGatheringPage> createState() => _DataGatheringPageState();
}

class _DataGatheringPageState extends State<DataGatheringPage> {
  final GlobalKey _serialKey = GlobalKey();
  final GlobalKey _ercSealKey = GlobalKey();
  final GlobalKey _locationKey = GlobalKey();
  final GlobalKey _photoKey = GlobalKey();

  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocusNode = FocusNode();
  final _formKey = GlobalKey<FormState>();

  // Search/account
  final _accountController = TextEditingController();
  final _meterSerialController = TextEditingController();
  final _remarksController = TextEditingController();
  final _meterBrandController = TextEditingController();
  final _meterTypeController = TextEditingController();
  final _meterFormController = TextEditingController();
  final _wireController = TextEditingController();
  final _meterClassController = TextEditingController();
  final _meterBrandFocusNode = FocusNode();
  final _meterTypeFocusNode = FocusNode();
  final _meterFormFocusNode = FocusNode();
  final _wireFocusNode = FocusNode();
  final _meterClassFocusNode = FocusNode();

  String? customerName;
  String? customerAddress;
  String? customerType;
  String? customerStatus;
  String? selectedAccountNo; // ✅ REAL account_no from DB

  String? selectedZone;
  String? selectedBarangay;

  // Zones from data file
  final List<String> _zones = ['01', '02', '03', '04'];

  // Sta. Rita Barangays
  final List<String> _barangays = [
    'Becuran',
    'Dila-dila',
    'San Agustin',
    'San Basilio',
    'San Isidro',
    'San Jose(POB)',
    'San Juan',
    'San Matias',
    'San Vicente',
    'Santa Monica',
    'Sto. Tomas',
    'Wawa'
  ];

  // Dropdown data (loaded from database)
  // ✅ Base meter brands list (from requirements)
  static const List<String> _baseMeterBrands = [
    "POWER",
    "METRIX",
    "GE",
    "EDMI",
    "WE LEAD PO",
    "ITECHENE",
    "ITCHENE",
    "ACLARA",
    "ENERTEK",
    "SEOCHANG",
    "GE I-210",
    "YES PINOY",
    "LANDIS+GYR",
    "ABB",
    "GE CL100"
  ];

  // ✅ Base meter types list (from requirements)
  static const List<String> _baseMeterTypes = [
    "HXE12",
    "WLP-1S",
    "WLP-1S-2",
    "I-210",
    "I-210+",
    "I-70-S",
    "NA68",
    "MK61",
    "LEM12",
    "SCS1211",
    "KV2C",
    "LMM30",
    "FMIS",
    "ALF",
    "AB1",
    "IS"
  ];

  // ✅ Base meter forms list (from database/common values)
  static const List<String> _baseMeterForms = [
    "Form 1S / 2S",
    "Form 12S",
    "Form 9S",
    "Form 16S",
    "CT Meter",
    "Others"
  ];

  // ✅ Base wires list (from database/common values)
  static const List<String> _baseWires = ["2W", "3W", "4W", "CT"];

  // ✅ Base classes list (from requirements)
  static const List<String> _baseMeterClasses = [
    "Class 15",
    "Class 30",
    "Class 100",
    "Class 200"
  ];

  List<String> _meterBrands = [];
  List<String> _meterTypes = [];
  List<String> _meterForms = [];
  List<String> _wires = [];
  List<String> _classes = [];

  bool _dropdownsLoaded = false;

  // Selected meter values
  String? meterBrand; // Now managed via _meterBrandController
  String? meterType; // Now managed via _meterTypeController
  String? meterForm; // Now managed via _meterFormController
  String? wire; // Now managed via _wireController
  String? meterClass; // Now managed via _meterClassController
  bool? ercSeal;
  bool _meterSerialNotReadable = false;
  static const String _notReadableLabel = 'Not readable';

  // Location & Image
  double? latitude;
  double? longitude;
  File? _imageFile;

  bool saving = false;
  bool searching = false;
  bool locating = false;
  bool takingPhoto = false;
  String _searchBy = 'Account No';

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
    selectedZone = null;
    selectedBarangay = null;
  }

  // ✅ LOAD DROPDOWN DATA FROM DATABASE
  Future<void> _loadDropdownData() async {
    try {
      print('🔵 [LOAD DATA] Starting to load dropdown data from database...');
      final db = DBHelper();

      // Get brands from database and merge with base list
      print('🔵 [LOAD DATA] Fetching brands from database...');
      final dbBrands = await db.getMeterBrands();
      print(
          '🔵 [LOAD DATA] Brands from DB: $dbBrands (count: ${dbBrands.length})');

      print('🔵 [LOAD DATA] Fetching types from database...');
      final types = await db.getMeterTypes();
      print('🔵 [LOAD DATA] Types from DB: $types (count: ${types.length})');

      print('🔵 [LOAD DATA] Fetching forms from database...');
      final forms = await db.getMeterForms();
      print('🔵 [LOAD DATA] Forms from DB: $forms (count: ${forms.length})');

      print('🔵 [LOAD DATA] Fetching wires from database...');
      final wires = await db.getWires();
      print('🔵 [LOAD DATA] Wires from DB: $wires (count: ${wires.length})');

      print('🔵 [LOAD DATA] Fetching classes from database...');
      final classes = await db.getMeterClasses();
      print(
          '🔵 [LOAD DATA] Classes from DB: $classes (count: ${classes.length})');

      if (mounted) {
        setState(() {
          // ✅ Merge base brands with database brands (no duplicates, case-insensitive)
          final allBrands = <String>{};
          allBrands.addAll(_baseMeterBrands);
          for (var brand in dbBrands) {
            if (brand.isNotEmpty) {
              allBrands.add(brand);
            }
          }
          _meterBrands = allBrands.toList()..sort();
          print(
              '🟢 [LOAD DATA] Final brands list: $_meterBrands (count: ${_meterBrands.length})');

          // ✅ Merge base types with database types (no duplicates, case-insensitive)
          final allTypes = <String>{};
          allTypes.addAll(_baseMeterTypes);
          for (var type in types) {
            if (type.isNotEmpty) {
              allTypes.add(type);
            }
          }
          _meterTypes = allTypes.toList()..sort();
          print(
              '🟢 [LOAD DATA] Final types list: $_meterTypes (count: ${_meterTypes.length})');

          // ✅ Merge base forms with database forms (no duplicates)
          final allForms = <String>{};
          allForms.addAll(_baseMeterForms);
          for (var form in forms) {
            if (form.isNotEmpty) {
              allForms.add(form);
            }
          }
          _meterForms = allForms.toList()..sort();
          print(
              '🟢 [LOAD DATA] Final forms list: $_meterForms (count: ${_meterForms.length})');

          // ✅ Merge base wires with database wires (no duplicates)
          final allWires = <String>{};
          allWires.addAll(_baseWires);
          print('🟢 [LOAD DATA] Base wires: $_baseWires');
          for (var wire in wires) {
            if (wire.isNotEmpty) {
              allWires.add(wire);
            }
          }
          _wires = allWires.toList()..sort();
          print(
              '🟢 [LOAD DATA] Final wires list: $_wires (count: ${_wires.length})');

          // ✅ Merge base classes with database classes (no duplicates)
          final allClasses = <String>{};
          allClasses.addAll(_baseMeterClasses);
          print('🟢 [LOAD DATA] Base classes: $_baseMeterClasses');
          for (var cls in classes) {
            if (cls.isNotEmpty) {
              allClasses.add(cls);
            }
          }
          _classes = allClasses.toList()..sort();
          print(
              '🟢 [LOAD DATA] Final classes list: $_classes (count: ${_classes.length})');

          _dropdownsLoaded = true;
          print('✅ [LOAD DATA] All dropdown data loaded successfully!');

          // ✅ NO DEFAULT VALUES - Let user select or autofill will set them
          // Dropdowns will be null until account is selected or user manually selects
        });
      }
    } catch (e) {
      print('❌ [LOAD DATA] Error loading dropdown data: $e');
      print('❌ [LOAD DATA] Stack trace: ${StackTrace.current}');
      // Set fallback values on error
      if (mounted) {
        setState(() {
          _meterBrands = List.from(_baseMeterBrands);
          _meterTypes = List.from(_baseMeterTypes);
          _meterForms = List.from(_baseMeterForms);
          _wires = List.from(_baseWires);
          _classes = List.from(_baseMeterClasses);
          _dropdownsLoaded = true;
          print('⚠️ [LOAD DATA] Using fallback values due to error');

          // ✅ NO DEFAULT VALUES - Keep null until autofill or user selection
        });
      }
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _accountController.dispose();
    _meterSerialController.dispose();
    _remarksController.dispose();
    _meterBrandController.dispose();
    _meterTypeController.dispose();
    _meterFormController.dispose();
    _wireController.dispose();
    _meterClassController.dispose();
    _meterBrandFocusNode.dispose();
    _meterTypeFocusNode.dispose();
    _meterFormFocusNode.dispose();
    _wireFocusNode.dispose();
    _meterClassFocusNode.dispose();
    super.dispose();
  }

  // Map zones to barangays
  String? _zoneToBarangay(String zone) {
    switch (zone) {
      case "01":
        return "San Isidro";
      case "02":
        return "San Matias";
      case "03":
        return "Dila-dila";
      case "04":
        return "San Jose(POB)";
      default:
        return null; // ✅ SAFE
    }
  }

  // MULTI-MATCH SEARCH
  Future<void> _searchAccount() async {
    final q = _accountController.text.trim();

    if (q.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enter search value')));
      return;
    }

    setState(() => searching = true);

    final db = DBHelper();
    final matches = _searchBy == 'Meter Serial'
        ? await db.searchConcessionaireByMeterSerial(q)
        : await db.searchConcessionaireMulti(q);

    if (matches.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Account not found")));
      setState(() => searching = false);
      return;
    }

    // MULTIPLE MATCHES — SHOW POPUP
    if (matches.length > 1) {
      final selected = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text("Select Account (${matches.length} found)"),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * 0.5,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: matches.length,
                separatorBuilder: (_, __) => Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = matches[index];
                  return ListTile(
                    title: Text(
                      row['account_no'] ?? '',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 4),
                        Text(row['name'] ?? ''),
                        if (row['address'] != null &&
                            row['address'].toString().isNotEmpty)
                          Text(
                            row['address'],
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                    onTap: () => Navigator.pop(context, row),
                  );
                },
              ),
            ),
          );
        },
      );

      if (selected == null) {
        setState(() => searching = false);
        return;
      }

      await _applySelectedConcessionaire(selected);
    } else {
      await _applySelectedConcessionaire(matches.first);
    }

    setState(() => searching = false);

    // ✅ SHOW SUCCESS FEEDBACK
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Account loaded successfully'),
          backgroundColor: Colors.green.shade700,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  // FILL CUSTOMER + METER DATA SAFELY (no dropdown crashes)
  Future<void> _applySelectedConcessionaire(Map<String, dynamic> data) async {
    // ✅ Wait for dropdowns to be loaded if not already
    if (!_dropdownsLoaded) {
      await _loadDropdownData();
    }

    // ✅ DEBUG: Print available meter data
    print('DEBUG - Meter data from DB:');
    print('  meter_brand: ${data['meter_brand']}');
    print('  meter_serial: ${data['meter_serial']}');
    print('  meter_type: ${data['meter_type']}');
    print('  meter_form: ${data['meter_form']}');
    print('  wire: ${data['wire']}');
    print('  meter_class: ${data['meter_class']}');
    print('DEBUG - Available dropdowns:');
    print('  brands: $_meterBrands');
    print('  types: $_meterTypes');
    print('  forms: $_meterForms');
    print('  wires: $_wires');
    print('  classes: $_classes');

    setState(() {
      // Required account binding
      selectedAccountNo = data['account_no'];

      // ✅ AUTO-FILL ACCOUNT NUMBER IN SEARCH FIELD
      _accountController.text = data['account_no'] ?? '';

      // Customer info (AUTO-FILL)
      customerName = data['name']?.toString().trim();
      // ✅ USE ACTUAL ADDRESS FROM JSON/DB (not generic)
      final addressValue = data['address']?.toString().trim();
      customerAddress = (addressValue != null &&
              addressValue.isNotEmpty &&
              addressValue.toLowerCase() != 'nan' &&
              addressValue != 'NaN')
          ? addressValue
          : null; // Show "—" in UI if empty
      customerType = data['type']?.toString().trim();
      customerStatus = data['status']?.toString().trim();

      // Optional context (filters hidden for now, but keep values for later use)
      final zoneValue = data['zone']?.toString();
      if (zoneValue != null && _zones.contains(zoneValue)) {
        selectedZone = zoneValue;
      } else {
        selectedZone = null;
      }

      final brgyValue =
          data['barangay']?.toString() ?? _zoneToBarangay(data['zone']);
      if (brgyValue != null && _barangays.contains(brgyValue)) {
        selectedBarangay = brgyValue;
      } else {
        selectedBarangay = null;
      }

      // ✅ AUTO-FILL METER SERIAL (always set if available)
      final meterSerialValue = data['meter_serial']?.toString().trim();
      if (meterSerialValue != null &&
          meterSerialValue.isNotEmpty &&
          meterSerialValue.toLowerCase() != 'null' &&
          meterSerialValue.toLowerCase() != 'nan' &&
          meterSerialValue != 'NaN' &&
          meterSerialValue != 'NULL') {
        final isNotReadable =
            meterSerialValue.toLowerCase() == _notReadableLabel.toLowerCase();
        _meterSerialController.text = meterSerialValue;
        _meterSerialNotReadable = isNotReadable;
      } else {
        _meterSerialNotReadable = false;
      }

      // ✅ AUTO-FILL METER BRAND (set if available, always editable)
      final meterBrandValue = data['meter_brand']?.toString().trim();
      if (meterBrandValue != null &&
          meterBrandValue.isNotEmpty &&
          meterBrandValue.toLowerCase() != 'null' &&
          meterBrandValue.toLowerCase() != 'nan' &&
          meterBrandValue != 'NaN' &&
          meterBrandValue != 'NULL') {
        // Set the text controller for autocomplete field
        _meterBrandController.text = meterBrandValue;
        meterBrand = meterBrandValue;

        // If value not in list, add it (case-insensitive check)
        final exists = _meterBrands
            .any((b) => b.toLowerCase() == meterBrandValue.toLowerCase());
        if (!exists) {
          _meterBrands.add(meterBrandValue);
          _meterBrands.sort();
        }
      }

      // ✅ AUTO-FILL METER TYPE (set if available, always editable)
      final meterTypeValue = data['meter_type']?.toString().trim();
      if (meterTypeValue != null &&
          meterTypeValue.isNotEmpty &&
          meterTypeValue.toLowerCase() != 'null' &&
          meterTypeValue.toLowerCase() != 'nan' &&
          meterTypeValue != 'NaN' &&
          meterTypeValue != 'NULL') {
        // Set the text controller for autocomplete field
        _meterTypeController.text = meterTypeValue;
        meterType = meterTypeValue;

        // If value not in list, add it (case-insensitive check)
        final exists = _meterTypes
            .any((t) => t.toLowerCase() == meterTypeValue.toLowerCase());
        if (!exists) {
          _meterTypes.add(meterTypeValue);
          _meterTypes.sort();
        }
      }

      // ✅ AUTO-FILL METER FORM (set if available, always editable)
      final meterFormValue = data['meter_form']?.toString().trim();
      if (meterFormValue != null &&
          meterFormValue.isNotEmpty &&
          meterFormValue.toLowerCase() != 'null' &&
          meterFormValue.toLowerCase() != 'nan' &&
          meterFormValue != 'NaN' &&
          meterFormValue != 'NULL') {
        // Set the text controller for autocomplete field
        _meterFormController.text = meterFormValue;
        meterForm = meterFormValue;

        // If value not in list, add it (case-insensitive check)
        final exists = _meterForms
            .any((f) => f.toLowerCase() == meterFormValue.toLowerCase());
        if (!exists) {
          _meterForms.add(meterFormValue);
          _meterForms.sort();
        }
      }

      // ✅ AUTO-FILL WIRE (set if available, always editable)
      final wireValue = data['wire']?.toString().trim();
      if (wireValue != null &&
          wireValue.isNotEmpty &&
          wireValue.toLowerCase() != 'null' &&
          wireValue.toLowerCase() != 'nan' &&
          wireValue != 'NaN' &&
          wireValue != 'NULL') {
        // Normalize wire value (e.g., "2" -> "2W")
        String normalizedWire = wireValue;
        final wireNum = int.tryParse(wireValue);
        if (wireNum != null) {
          normalizedWire = '${wireNum}W';
        }

        // Set the text controller for autocomplete field
        _wireController.text = normalizedWire;
        wire = normalizedWire;

        // If value not in list, add it (case-insensitive check)
        final exists =
            _wires.any((w) => w.toLowerCase() == normalizedWire.toLowerCase());
        if (!exists) {
          _wires.add(normalizedWire);
          _wires.sort();
        }
      }

      // ✅ AUTO-FILL METER CLASS (set if available, always editable)
      final meterClassValue = data['meter_class']?.toString().trim();
      if (meterClassValue != null &&
          meterClassValue.isNotEmpty &&
          meterClassValue.toLowerCase() != 'null' &&
          meterClassValue.toLowerCase() != 'nan' &&
          meterClassValue != 'NaN' &&
          meterClassValue != 'NULL') {
        // Normalize class value (e.g., "15" -> "Class 15")
        String normalizedClass = meterClassValue;
        final classNum = int.tryParse(meterClassValue);
        if (classNum != null) {
          normalizedClass = 'Class $classNum';
        } else if (!meterClassValue.toLowerCase().startsWith('class')) {
          // If it's a string but doesn't start with "Class", keep as-is
          normalizedClass = meterClassValue;
        }

        // Set the text controller for autocomplete field
        _meterClassController.text = normalizedClass;
        meterClass = normalizedClass;

        // If value not in list, add it (case-insensitive check)
        final exists = _classes
            .any((c) => c.toLowerCase() == normalizedClass.toLowerCase());
        if (!exists) {
          _classes.add(normalizedClass);
          _classes.sort();
        }
      }
    });

    // ✅ AUTO-FILL FROM EXISTING METER_INFO (if available)
    final accountNo = data['account_no']?.toString();
    if (accountNo != null && accountNo.isNotEmpty) {
      try {
        final db = DBHelper();
        final existingMeterInfo =
            await db.getLatestMeterInfoByAccount(accountNo);

        if (existingMeterInfo != null) {
          setState(() {
            // Autofill meter brand (if valid and not already set)
            if (existingMeterInfo.meterBrand.isNotEmpty &&
                _meterBrands.contains(existingMeterInfo.meterBrand)) {
              meterBrand = existingMeterInfo.meterBrand;
            }

            // Autofill meter type (if valid and not already set)
            if (existingMeterInfo.meterType.isNotEmpty &&
                _meterTypeController.text.isEmpty) {
              _meterTypeController.text = existingMeterInfo.meterType;
              meterType = existingMeterInfo.meterType;
              // Add to list if not present
              if (!_meterTypes.contains(existingMeterInfo.meterType)) {
                _meterTypes.add(existingMeterInfo.meterType);
                _meterTypes.sort();
              }
            }

            // Autofill meter form (if valid and not already set)
            if (existingMeterInfo.meterForm.isNotEmpty &&
                _meterFormController.text.isEmpty) {
              _meterFormController.text = existingMeterInfo.meterForm;
              meterForm = existingMeterInfo.meterForm;
              if (!_meterForms.contains(existingMeterInfo.meterForm)) {
                _meterForms.add(existingMeterInfo.meterForm);
                _meterForms.sort();
              }
            }

            // Autofill meter serial (if not already set from concessionaires)
            if (existingMeterInfo.meterSerial.isNotEmpty &&
                _meterSerialController.text.isEmpty) {
              _meterSerialController.text = existingMeterInfo.meterSerial;
              _meterSerialNotReadable =
                  existingMeterInfo.meterSerial.toLowerCase() ==
                      _notReadableLabel.toLowerCase();
            }

            // Autofill wire (if valid and not already set)
            if (existingMeterInfo.wire.isNotEmpty &&
                _wireController.text.isEmpty) {
              _wireController.text = existingMeterInfo.wire;
              wire = existingMeterInfo.wire;
              if (!_wires.contains(existingMeterInfo.wire)) {
                _wires.add(existingMeterInfo.wire);
                _wires.sort();
              }
            }

            // Autofill meter class (if valid and not already set)
            if (existingMeterInfo.meterClass.isNotEmpty &&
                _meterClassController.text.isEmpty) {
              _meterClassController.text = existingMeterInfo.meterClass;
              meterClass = existingMeterInfo.meterClass;
              if (!_classes.contains(existingMeterInfo.meterClass)) {
                _classes.add(existingMeterInfo.meterClass);
                _classes.sort();
              }
            }

            // Autofill ERC seal
            ercSeal = existingMeterInfo.ercSeal;

            // Autofill location (if available)
            if (existingMeterInfo.latitude != null &&
                existingMeterInfo.longitude != null) {
              latitude = existingMeterInfo.latitude;
              longitude = existingMeterInfo.longitude;
            }
          });
        }
      } catch (e) {
        // Silently fail - autofill from meter_info is optional
        print('Error fetching meter info: $e');
      }
    }
  }

  // GPS OFFLINE-FALLBACK
  Future<void> _locateMe() async {
    setState(() => locating = true);

    try {
      final pos = await GeolocationService.getCurrentPosition();

      setState(() {
        latitude = pos.latitude;
        longitude = pos.longitude;
      });
    } catch (e) {
      // FALLBACK: best last known location
      try {
        final lastPos = await Geolocator.getLastKnownPosition();
        if (lastPos != null) {
          setState(() {
            latitude = lastPos.latitude;
            longitude = lastPos.longitude;
          });

          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Using last known location")));
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Unable to get location")));
        }
      } catch (e2) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Location unavailable")));
      }
    } finally {
      setState(() => locating = false);
    }
  }

  // SCAN BUTTON (placeholder)
  Future<void> _scanMeterSerial() async {
    final scannedValue = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanPage()),
    );

    if (scannedValue != null && scannedValue.isNotEmpty) {
      setState(() {
        _meterSerialController.text =
            scannedValue.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Meter serial scanned')),
      );
    }
  }

  // CAMERA
  Future<void> _takePhoto() async {
    if (takingPhoto) return; // ⛔ prevent double tap

    setState(() => takingPhoto = true);

    try {
      final file = await ImageService.pickImage();

      if (!mounted) return; // ⛔ widget disposed

      if (file != null) {
        setState(() {
          _imageFile = file; // ✅ persist image
        });

        // Optional success feedback
        HapticFeedback.lightImpact();
      } else {
        // User cancelled camera
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo capture cancelled')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => takingPhoto = false);
      }
    }
  }

  String generateReferenceNo() {
    return 'INS-${DateTime.now().millisecondsSinceEpoch}';
  }

  // SAVE
  Future<void> _saveInfo() async {
    if (saving) return; // ⛔ prevent double submit

    setState(() => saving = true);

    try {
      // 🚫 BLOCK SAVE IF ANY REQUIRED FIELD IS MISSING
      if (!_validateBeforeSave()) {
        return;
      }

      // ✅ Get meter brand from controller (allows custom input)
      final brandValue = _meterBrandController.text.trim();
      if (brandValue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter meter brand'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        setState(() => saving = false);
        return;
      }

      // ✅ Save new brand to database if it's not in the list
      if (!_meterBrands.contains(brandValue)) {
        await _saveNewBrandToDatabase(brandValue);
        setState(() {
          _meterBrands.add(brandValue);
          _meterBrands.sort();
        });
      }

      // ✅ Get meter type from controller (allows custom input)
      final typeValue = _meterTypeController.text.trim();
      if (typeValue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter meter type'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        setState(() => saving = false);
        return;
      }

      // ✅ Save new type to database if it's not in the list
      if (!_meterTypes.any((t) => t.toLowerCase() == typeValue.toLowerCase())) {
        setState(() {
          _meterTypes.add(typeValue);
          _meterTypes.sort();
        });
      }

      // ✅ Get meter form from controller (allows custom input)
      final formValue = _meterFormController.text.trim();
      if (formValue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter meter form'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        setState(() => saving = false);
        return;
      }

      // ✅ Get wire from controller (allows custom input)
      final wireValue = _wireController.text.trim();
      if (wireValue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter wire'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        setState(() => saving = false);
        return;
      }

      // ✅ Get meter class from controller (allows custom input)
      final classValue = _meterClassController.text.trim();
      if (classValue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter meter class'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        setState(() => saving = false);
        return;
      }

      // ✅ Save new values to lists if they don't exist
      if (!_meterForms.any((f) => f.toLowerCase() == formValue.toLowerCase())) {
        setState(() {
          _meterForms.add(formValue);
          _meterForms.sort();
        });
      }
      if (!_wires.any((w) => w.toLowerCase() == wireValue.toLowerCase())) {
        setState(() {
          _wires.add(wireValue);
          _wires.sort();
        });
      }
      if (!_classes.any((c) => c.toLowerCase() == classValue.toLowerCase())) {
        setState(() {
          _classes.add(classValue);
          _classes.sort();
        });
      }

      final meterSerialValue = _meterSerialNotReadable
          ? _notReadableLabel
          : _meterSerialController.text.trim();

      final info = MeterInfo(
        accountNo: selectedAccountNo!,
        meterBrand: brandValue,
        meterType: typeValue,
        meterForm: formValue,
        meterSerial: meterSerialValue,
        wire: wireValue,
        meterClass: classValue,
        ercSeal: ercSeal!,
        latitude: latitude,
        longitude: longitude,
        imagePath: _imageFile?.path,
        imageSynced: _imageFile == null ? 1 : 0,
        deviceId: Session.technicianEmail,
        remarks: _remarksController.text.trim().isEmpty
            ? null
            : _remarksController.text.trim(),
        referenceNo: generateReferenceNo(),
        synced: 0,
        createdAt: DateTime.now().toIso8601String(),
      );

      final id = await DBHelper().insertMeterInfo(info);

      _successFeedback();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved successfully (ID: $id)'),
          backgroundColor: Colors.green.shade700,
        ),
      );

      _resetForm(); // ✅ only here
      // Give focus back to Search Account field
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    } catch (e) {
      _errorFeedback();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false); // ✅ ALWAYS EXECUTES
      }
    }
  }

  void _resetForm() {
    setState(() {
      selectedAccountNo = null;
      _accountController.clear();
      customerName = null;
      customerAddress = null;
      customerStatus = null;
      customerType = null;

      // ✅ RESET TO NULL - No placeholders, user must select or autofill will set
      _meterBrandController.clear();
      meterBrand = null;
      _meterTypeController.clear();
      meterType = null;
      _meterFormController.clear();
      meterForm = null;
      _meterSerialController.clear();
      _remarksController.clear();
      _wireController.clear();
      wire = null;
      _meterClassController.clear();
      meterClass = null;
      ercSeal = null;
      _meterSerialNotReadable = false;
      latitude = null;
      longitude = null;
      _imageFile = null;
    });
    _formKey.currentState?.reset();
  }

  // ✅ SAVE NEW BRAND TO DATABASE
  // Note: New brands are automatically saved when meter_info is saved
  // They will be available in future dropdowns via getMeterBrands() which
  // queries both concessionaires and meter_info tables
  Future<void> _saveNewBrandToDatabase(String brand) async {
    // Brand will be saved with meter_info, no need for separate operation
    print('New brand "$brand" will be saved with meter info');
  }

  void _successFeedback() {
    // Light vibration + system click
    HapticFeedback.lightImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _errorFeedback() {
    // Strong vibration + alert sound
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  bool _validateBeforeSave() {
    if (selectedAccountNo == null) {
      _showValidationError('Please search and select a valid account');
      _searchFocusNode.requestFocus();
      return false;
    }

    // 1️⃣ FORM VALIDATION (text fields, dropdowns)
    if (!_formKey.currentState!.validate()) {
      _scrollTo(_serialKey);
      _showValidationError('Please complete required fields');
      return false;
    }

    // 2️⃣ ERC Seal
    if (ercSeal == null) {
      _scrollTo(_ercSealKey);
      _showValidationError('Please indicate ERC Seal status');
      return false;
    }

    // 3️⃣ Location
    if (latitude == null || longitude == null) {
      _scrollTo(_locationKey);
      _showValidationError('Please capture location');
      return false;
    }

    // 4️⃣ Photo
    if (_imageFile == null) {
      _scrollTo(_photoKey);
      _showValidationError('Please take a meter photo');
      return false;
    }

    return true;
  }

  void _showValidationError(String message) {
    _errorFeedback();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;

    Scrollable.ensureVisible(
      context,
      duration: Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      alignment: 0.2,
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[900]),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // APPBAR WITH LOGOS
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        toolbarHeight: 70,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: EdgeInsets.all(4),
              child: Image.asset('assets/images/pelco_logo.png', height: 45),
            ),
            Padding(
              padding: EdgeInsets.all(4),
              child:
                  Image.asset('assets/images/novusurge_logo.png', height: 45),
            ),
          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: ListView(
            controller: _scrollController,
            children: [
              // INSPECTION LOGO
              SizedBox(height: 10),
              Center(
                child: Image.asset(
                  'assets/images/inspection_icon.png',
                  height: 100,
                ),
              ),
              SizedBox(height: 16),

              // FILTERS (HIDDEN - will use later)
              // Text("Filters", style: TextStyle(fontWeight: FontWeight.bold)),
              // SizedBox(height: 8),
              // Row(
              //   children: [
              //     Expanded(
              //       child: DropdownButtonFormField<String>(
              //         decoration: InputDecoration(
              //           labelText: 'Zone',
              //           border: OutlineInputBorder(),
              //         ),
              //         value: selectedZone,
              //         items: [
              //           DropdownMenuItem(value: null, child: Text("All Zones")),
              //           ..._zones.map((z) =>
              //               DropdownMenuItem(value: z, child: Text("Zone $z")))
              //         ],
              //         onChanged: (v) => setState(() => selectedZone = v),
              //       ),
              //     ),
              //     SizedBox(width: 10),
              //     Expanded(
              //       child: DropdownButtonFormField<String>(
              //         decoration: InputDecoration(
              //           labelText: 'Barangay',
              //           border: OutlineInputBorder(),
              //         ),
              //         value: selectedBarangay,
              //         items: [
              //           DropdownMenuItem(
              //               value: null, child: Text("All Barangays")),
              //           ..._barangays.map(
              //               (b) => DropdownMenuItem(value: b, child: Text(b)))
              //         ],
              //         onChanged: (v) => setState(() => selectedBarangay = v),
              //       ),
              //     ),
              //   ],
              // ),
              // SizedBox(height: 16),

              // SEARCH ROW
              DropdownButtonFormField<String>(
                value: _searchBy,
                decoration: InputDecoration(
                  labelText: 'Search By',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'Account No', child: Text('Account Number')),
                  DropdownMenuItem(
                      value: 'Meter Serial', child: Text('Meter Serial Number')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _searchBy = value);
                  _accountController.clear();
                },
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _accountController,
                      focusNode: _searchFocusNode,
                      decoration: InputDecoration(
                        labelText: _searchBy == 'Meter Serial'
                            ? 'Search meter serial'
                            : 'Search account',
                        hintText: _searchBy == 'Meter Serial'
                            ? 'Enter meter serial number'
                            : 'Enter account number',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: searching ? null : _searchAccount,
                    icon: searching
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.search),
                    label: Text("Search"),
                  ),
                ],
              ),

              SizedBox(height: 12),

              // CUSTOMER DETAILS
              if (selectedAccountNo != null)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border:
                        Border.all(color: Colors.green.shade300, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green.shade700, size: 20),
                          SizedBox(width: 8),
                          Text('Customer Details',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade900)),
                        ],
                      ),
                      SizedBox(height: 8),
                      _buildDetailRow('Account', selectedAccountNo ?? '—'),
                      _buildDetailRow('Name', customerName ?? '—'),
                      _buildDetailRow('Address', customerAddress ?? '—'),
                      _buildDetailRow('Type', customerType ?? '—'),
                      _buildDetailRow('Status', customerStatus ?? '—'),
                    ],
                  ),
                )
              else
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Customer Details',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Search and select an account to view details',
                          style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: Colors.grey[600])),
                    ],
                  ),
                ),

              SizedBox(height: 18),

              // METER FIELDS (only show when dropdowns are loaded)
              if (!_dropdownsLoaded)
                Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                // METER BRAND - Editable Autocomplete Field
                RawAutocomplete<String>(
                  textEditingController: _meterBrandController,
                  focusNode: _meterBrandFocusNode,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase().trim();
                    if (query.isEmpty) {
                      // Show all brands when empty - including base brands
                      return _meterBrands;
                    }
                    // Filter brands that match the query
                    return _meterBrands
                        .where((brand) => brand.toLowerCase().contains(query));
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, child) {
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Meter Brand',
                            hintText: 'Type or select meter brand',
                            border: OutlineInputBorder(),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      textEditingController.clear();
                                      if (mounted) {
                                        setState(() {
                                          meterBrand = null;
                                        });
                                      }
                                    },
                                  )
                                : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Required';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (mounted) {
                              setState(() {
                                meterBrand =
                                    value.trim().isEmpty ? null : value.trim();
                              });
                            }
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                    );
                  },
                  onSelected: (String selection) {
                    _meterBrandController.text = selection;
                    setState(() {
                      meterBrand = selection;
                    });
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    if (options.isEmpty) {
                      return SizedBox.shrink();
                    }
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () {
                                  onSelected(option);
                                },
                                child: Container(
                                  padding: EdgeInsets.all(16.0),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(option),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 12),

                // METER TYPE - Editable Autocomplete Field
                RawAutocomplete<String>(
                  textEditingController: _meterTypeController,
                  focusNode: _meterTypeFocusNode,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase().trim();
                    if (query.isEmpty) {
                      // Show all types when empty - including base types
                      return _meterTypes;
                    }
                    // Filter types that match the query
                    return _meterTypes
                        .where((type) => type.toLowerCase().contains(query));
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, child) {
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Meter Type',
                            hintText: 'Type or select meter type',
                            border: OutlineInputBorder(),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      textEditingController.clear();
                                      if (mounted) {
                                        setState(() {
                                          meterType = null;
                                        });
                                      }
                                    },
                                  )
                                : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Required';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (mounted) {
                              setState(() {
                                meterType =
                                    value.trim().isEmpty ? null : value.trim();
                              });
                            }
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                    );
                  },
                  onSelected: (String selection) {
                    _meterTypeController.text = selection;
                    setState(() {
                      meterType = selection;
                    });
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    if (options.isEmpty) {
                      return SizedBox.shrink();
                    }
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () {
                                  onSelected(option);
                                },
                                child: Container(
                                  padding: EdgeInsets.all(16.0),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(option),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 12),

                // METER FORM - Editable Autocomplete Field
                RawAutocomplete<String>(
                  textEditingController: _meterFormController,
                  focusNode: _meterFormFocusNode,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase().trim();
                    if (query.isEmpty) {
                      return _meterForms;
                    }
                    return _meterForms
                        .where((form) => form.toLowerCase().contains(query));
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, child) {
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Meter Form',
                            hintText: 'Type or select meter form',
                            border: OutlineInputBorder(),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      textEditingController.clear();
                                      if (mounted) {
                                        setState(() {
                                          meterForm = null;
                                        });
                                      }
                                    },
                                  )
                                : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Required';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (mounted) {
                              setState(() {
                                meterForm =
                                    value.trim().isEmpty ? null : value.trim();
                              });
                            }
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                    );
                  },
                  onSelected: (String selection) {
                    _meterFormController.text = selection;
                    setState(() {
                      meterForm = selection;
                    });
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    if (options.isEmpty) return SizedBox.shrink();
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () => onSelected(option),
                                child: Container(
                                  padding: EdgeInsets.all(16.0),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(option),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],

              SizedBox(height: 12),

              // SERIAL + SCAN (INLINE)
              Row(
                key: _serialKey,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _meterSerialController,
                      enabled: !_meterSerialNotReadable,
                      decoration: InputDecoration(
                        labelText: 'Meter Serial Number',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (_meterSerialNotReadable) return null;
                        return (v == null || v.isEmpty) ? 'Required' : null;
                      },
                    ),
                  ),
                  SizedBox(width: 10),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed:
                          _meterSerialNotReadable ? null : _scanMeterSerial,
                      child: Icon(Icons.qr_code_scanner),
                    ),
                  ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Meter serial not readable'),
                value: _meterSerialNotReadable,
                onChanged: (value) {
                  final checked = value ?? false;
                  setState(() {
                    _meterSerialNotReadable = checked;
                    if (checked) {
                      _meterSerialController.text = _notReadableLabel;
                    } else if (_meterSerialController.text ==
                        _notReadableLabel) {
                      _meterSerialController.clear();
                    }
                  });
                },
              ),

              if (_dropdownsLoaded) ...[
                SizedBox(height: 12),
                // WIRE - Editable Autocomplete Field
                RawAutocomplete<String>(
                  textEditingController: _wireController,
                  focusNode: _wireFocusNode,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase().trim();
                    print(
                        '🔵 [WIRE AUTOCOMPLETE] Query: "$query", Available wires: $_wires');
                    if (query.isEmpty) {
                      print(
                          '🟢 [WIRE AUTOCOMPLETE] Returning all wires: $_wires');
                      return _wires;
                    }
                    final filtered = _wires
                        .where((wire) => wire.toLowerCase().contains(query))
                        .toList();
                    print('🟢 [WIRE AUTOCOMPLETE] Filtered results: $filtered');
                    return filtered;
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, child) {
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Wire',
                            hintText: 'Type or select wire',
                            border: OutlineInputBorder(),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      textEditingController.clear();
                                      if (mounted) {
                                        setState(() {
                                          wire = null;
                                        });
                                      }
                                    },
                                  )
                                : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Required';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (mounted) {
                              setState(() {
                                wire =
                                    value.trim().isEmpty ? null : value.trim();
                              });
                            }
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                    );
                  },
                  onSelected: (String selection) {
                    print('🟢 [WIRE AUTOCOMPLETE] Selected: $selection');
                    _wireController.text = selection;
                    setState(() {
                      wire = selection;
                    });
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    print(
                        '🔵 [WIRE AUTOCOMPLETE] Building options view with ${options.length} options');
                    if (options.isEmpty) return SizedBox.shrink();
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () => onSelected(option),
                                child: Container(
                                  padding: EdgeInsets.all(16.0),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(option),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 12),
                // METER CLASS - Editable Autocomplete Field
                RawAutocomplete<String>(
                  textEditingController: _meterClassController,
                  focusNode: _meterClassFocusNode,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase().trim();
                    print(
                        '🔵 [CLASS AUTOCOMPLETE] Query: "$query", Available classes: $_classes');
                    if (query.isEmpty) {
                      print(
                          '🟢 [CLASS AUTOCOMPLETE] Returning all classes: $_classes');
                      return _classes;
                    }
                    final filtered = _classes
                        .where((cls) => cls.toLowerCase().contains(query))
                        .toList();
                    print(
                        '🟢 [CLASS AUTOCOMPLETE] Filtered results: $filtered');
                    return filtered;
                  },
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController textEditingController,
                      FocusNode focusNode,
                      VoidCallback onFieldSubmitted) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, child) {
                        return TextFormField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Class',
                            hintText: 'Type or select class',
                            border: OutlineInputBorder(),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear),
                                    onPressed: () {
                                      textEditingController.clear();
                                      if (mounted) {
                                        setState(() {
                                          meterClass = null;
                                        });
                                      }
                                    },
                                  )
                                : null,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Required';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (mounted) {
                              setState(() {
                                meterClass =
                                    value.trim().isEmpty ? null : value.trim();
                              });
                            }
                          },
                          onFieldSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                    );
                  },
                  onSelected: (String selection) {
                    print('🟢 [CLASS AUTOCOMPLETE] Selected: $selection');
                    _meterClassController.text = selection;
                    setState(() {
                      meterClass = selection;
                    });
                  },
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<String> onSelected,
                      Iterable<String> options) {
                    print(
                        '🔵 [CLASS AUTOCOMPLETE] Building options view with ${options.length} options');
                    if (options.isEmpty) return SizedBox.shrink();
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () => onSelected(option),
                                child: Container(
                                  padding: EdgeInsets.all(16.0),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey.shade200,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(option),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],

              SizedBox(height: 12),

              // ERC
              Text("ERC Seal", style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                key: _ercSealKey,
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: ercSeal,
                    onChanged: (v) => setState(() => ercSeal = v),
                  ),
                  Text("Yes"),
                  SizedBox(width: 24),
                  Radio<bool>(
                    value: false,
                    groupValue: ercSeal,
                    onChanged: (v) => setState(() => ercSeal = v),
                  ),
                  Text("No"),
                ],
              ),

              SizedBox(height: 12),

              // GPS
              Row(
                key: _locationKey,
                children: [
                  ElevatedButton.icon(
                    onPressed: locating ? null : _locateMe,
                    icon: locating
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.my_location),
                    label: Text("Locate Me"),
                  ),
                  SizedBox(width: 12),
                  if (latitude != null)
                    Expanded(
                      child: Text(
                        'Lat: ${latitude!.toStringAsFixed(6)}, Lon: ${longitude!.toStringAsFixed(6)}',
                      ),
                    ),
                ],
              ),

              // MAP PREVIEW
              if (latitude != null && longitude != null)
                Container(
                  height: 180,
                  margin: EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FlutterMap(
                    mapController: MapController(),
                    options: MapOptions(
                      initialCenter: LatLng(latitude!, longitude!),
                      initialZoom: 16,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                        userAgentPackageName: 'com.novusurge.inspection',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(latitude!, longitude!),
                            width: 80,
                            height: 80,
                            child: Icon(Icons.location_on,
                                size: 40, color: Colors.red),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 12),

              // PICTURE
              Row(
                key: _photoKey,
                children: [
                  ElevatedButton.icon(
                    onPressed: takingPhoto ? null : _takePhoto,
                    icon: takingPhoto
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.camera_alt),
                    label: Text("Take Photo"),
                  ),
                  SizedBox(width: 12),
                  if (_imageFile != null) Text("Image captured"),
                ],
              ),

              if (_imageFile != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Image.file(_imageFile!, height: 160),
                ),

              SizedBox(height: 20),

              // NOTES / REMARKS
              Text('Notes / Remarks',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(
                  hintText: 'Add notes or remarks (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                textInputAction: TextInputAction.newline,
              ),

              const SizedBox(height: 16),

              // SAVE
              ElevatedButton(
                onPressed: saving ? null : _saveInfo,
                style:
                    ElevatedButton.styleFrom(minimumSize: Size.fromHeight(44)),
                child: saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text("Save Information"),
              ),

              SizedBox(height: 12),

              // CLEAR BUTTON
              OutlinedButton(
                onPressed: _resetForm,
                style:
                    OutlinedButton.styleFrom(minimumSize: Size.fromHeight(44)),
                child: Text("Clear Form"),
              ),

              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
