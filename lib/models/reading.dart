import 'dart:convert';

class Reading {
  int? id;
  String accountNo;
  int previousReading;
  int presentReading;
  int? consumption;
  DateTime createdAt;
  String? deviceId;
  String? technicianId;
  String? referenceNo;
  int synced; // 0 or 1
  double? latitude;
  double? longitude;
  String? imagePath;

  Reading({
    this.id,
    required this.accountNo,
    required this.previousReading,
    required this.presentReading,
    this.consumption,
    DateTime? createdAt,
    this.deviceId,
    this.technicianId,
    this.referenceNo,
    this.synced = 0,
    this.latitude,
    this.longitude,
    this.imagePath,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'account_no': accountNo,
      'previous_reading': previousReading,
      'present_reading': presentReading,
      'consumption': consumption ?? (presentReading - previousReading),
      'created_at': createdAt.toIso8601String(),
      'device_id': deviceId,
      'technician_id': technicianId,
      'reference_no': referenceNo,
      'synced': synced,
      'latitude': latitude,
      'longitude': longitude,
      'image_path': imagePath,
    };
  }

  factory Reading.fromMap(Map<String, dynamic> map) {
    return Reading(
      id: map['id'] as int?,
      accountNo: map['account_no'],
      previousReading: map['previous_reading'],
      presentReading: map['present_reading'],
      consumption: map['consumption'],
      createdAt: DateTime.parse(map['created_at']),
      deviceId: map['device_id'],
      technicianId: map['technician_id'],
      referenceNo: map['reference_no'],
      synced: map['synced'] ?? 0,
      latitude:
          map['latitude'] is num ? (map['latitude'] as num).toDouble() : null,
      longitude:
          map['longitude'] is num ? (map['longitude'] as num).toDouble() : null,
      imagePath: map['image_path'],
    );
  }

  String toJson() => json.encode(toMap());
}
