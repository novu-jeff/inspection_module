class MeterInfo {
  final int? id;
  final String? accountNo;
  final String meterBrand;
  final String meterType;
  final String meterForm;
  final String meterSerial;
  final String wire;
  final String meterClass;
  final bool ercSeal;
  final double? latitude;
  final double? longitude;
  final String? imagePath;
  final int imageSynced;
  final String? deviceId;
  final String? remarks;
  final String referenceNo;
  final int synced;
  final String createdAt;

  MeterInfo({
    this.id,
    this.accountNo,
    required this.meterBrand,
    required this.meterType,
    required this.meterForm,
    required this.meterSerial,
    required this.wire,
    required this.meterClass,
    required this.ercSeal,
    this.latitude,
    this.longitude,
    this.imagePath,
    required this.imageSynced,
    this.deviceId,
    this.remarks,
    required this.referenceNo,
    required this.synced,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'account_no': accountNo,
      'meter_brand': meterBrand,
      'meter_type': meterType,
      'meter_form': meterForm,
      'meter_serial': meterSerial,
      'wire': wire,
      'meter_class': meterClass,
      'erc_seal': ercSeal ? 1 : 0,
      'latitude': latitude,
      'longitude': longitude,
      'image_path': imagePath,
      'image_synced': imageSynced,
      'device_id': deviceId,
      'remarks': remarks,
      'reference_no': referenceNo,
      'synced': synced,
      'created_at': createdAt,
    };
  }

  factory MeterInfo.fromMap(Map<String, dynamic> map) {
    return MeterInfo(
      id: map['id'],
      accountNo: map['account_no'],
      meterBrand: map['meter_brand'],
      meterType: map['meter_type'],
      meterForm: map['meter_form'],
      meterSerial: map['meter_serial'],
      wire: map['wire'],
      meterClass: map['meter_class'],
      ercSeal: map['erc_seal'] == 1,
      latitude: map['latitude'],
      longitude: map['longitude'],
      imagePath: map['image_path'],
      imageSynced: map['image_synced'] ?? 0,
      deviceId: map['device_id'],
      remarks: map['remarks'],
      referenceNo: map['reference_no'],
      synced: map['synced'],
      createdAt: map['created_at'],
    );
  }
}
