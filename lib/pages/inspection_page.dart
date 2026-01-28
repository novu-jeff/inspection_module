import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/reading.dart';
import '../services/db_helper.dart';
import '../services/geolocation_service.dart';
import '../services/image_service.dart';
import '../services/qr_service.dart';

class InspectionPage extends StatefulWidget {
  @override
  _InspectionPageState createState() => _InspectionPageState();
}

class _InspectionPageState extends State<InspectionPage> {
  final _formKey = GlobalKey<FormState>();
  final _accountController = TextEditingController();
  final _prevReadingController = TextEditingController();
  final _presentReadingController = TextEditingController();
  final _meterSerialController = TextEditingController();

  double? latitude;
  double? longitude;
  File? _imageFile;

  bool _loadingLocation = false;
  bool _saving = false;

  @override
  void dispose() {
    _accountController.dispose();
    _prevReadingController.dispose();
    _presentReadingController.dispose();
    _meterSerialController.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    setState(() => _loadingLocation = true);
    try {
      final pos = await GeolocationService.getCurrentPosition();
      setState(() {
        latitude = pos.latitude;
        longitude = pos.longitude;
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Location error: $e')));
    } finally {
      setState(() => _loadingLocation = false);
    }
  }

  Future<void> _pickImage() async {
    final file = await ImageService.pickImage();
    if (file != null) setState(() => _imageFile = file);
  }

  Future<void> _scanQr() async {
    try {
      final data = await QRService.scan(); // implement actual logic
      if (data != null) {
        // assume data contains accountNo and maybe previous reading
        setState(() {
          _accountController.text = data['account_no'] ?? '';
          _meterSerialController.text = data['meter_serial'] ?? '';
          if (data['last_reading'] != null) {
            _prevReadingController.text = data['last_reading'].toString();
          }
        });
      }
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('QR error: $e')));
    }
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _accountController.clear();
    _prevReadingController.clear();
    _presentReadingController.clear();
    _meterSerialController.clear();
    setState(() {
      latitude = null;
      longitude = null;
      _imageFile = null;
    });
  }

  Future<void> _saveReading() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final prev = int.tryParse(_prevReadingController.text) ?? 0;
    final present = int.tryParse(_presentReadingController.text) ?? 0;

    final r = Reading(
      accountNo: _accountController.text,
      previousReading: prev,
      presentReading: present,
      consumption: present - prev,
      latitude: latitude,
      longitude: longitude,
      imagePath: _imageFile?.path,
      synced: 0,
    );

    final db = DBHelper();
    final id = await db.insertReading(r);
    setState(() => _saving = false);

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Saved (id: $id)')));
    _clearForm();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateFormat.yMd().add_jm().format(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: Text('INSPECTION'),
        actions: [
          IconButton(icon: Icon(Icons.qr_code_scanner), onPressed: _scanQr),
          IconButton(icon: Icon(Icons.upload_file), onPressed: _pickImage),
          IconButton(
            icon: Icon(Icons.sync),
            onPressed: () {
              // trigger sync service (stub)
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text('Sync triggered')));
            },
          )
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(12.0),
        child: Column(
          children: [
            // Search / Customer info area (simplified)
            TextField(
              controller: _accountController,
              decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search account or scan QR'),
            ),

            SizedBox(height: 8),
            // Customer info placeholder
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              color: Colors.grey[200],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Customer Name',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Address: ---'),
                  Text('Type: ---'),
                  Text('Status: ---'),
                ],
              ),
            ),

            SizedBox(height: 8),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // Meter fields
                    TextFormField(
                      controller: _meterSerialController,
                      decoration: InputDecoration(labelText: 'Meter Serial'),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prevReadingController,
                            keyboardType: TextInputType.number,
                            decoration:
                                InputDecoration(labelText: 'Previous Reading'),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _presentReadingController,
                            keyboardType: TextInputType.number,
                            decoration:
                                InputDecoration(labelText: 'Present Reading'),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 12),
                    // GPS row
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _loadingLocation ? null : _getLocation,
                          icon: Icon(Icons.my_location),
                          label: Text(
                              _loadingLocation ? 'Locating...' : 'Locate Me'),
                        ),
                        SizedBox(width: 12),
                        if (latitude != null && longitude != null)
                          Expanded(
                              child: Text(
                                  'Lat: ${latitude!.toStringAsFixed(6)}, Long: ${longitude!.toStringAsFixed(6)}')),
                      ],
                    ),

                    SizedBox(height: 12),
                    // Image preview
                    _imageFile == null
                        ? Container(
                            height: 140,
                            color: Colors.grey[100],
                            child: Center(child: Text('No Image')),
                          )
                        : Image.file(_imageFile!, height: 140),

                    SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton(
                            onPressed: _clearForm, child: Text('CLEAR')),
                        SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _saving ? null : _saveReading,
                          child: _saving
                              ? CircularProgressIndicator()
                              : Text('UPDATE'),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Text('Timestamp: $now',
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
