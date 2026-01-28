class Customer {
  String accountNo;
  String name;
  String address;
  String type;
  String status;
  String meterSerial;
  int? lastReading;
  DateTime? lastReadingAt;

  Customer({
    required this.accountNo,
    required this.name,
    required this.address,
    this.type = 'Residential',
    this.status = 'Active',
    this.meterSerial = '',
    this.lastReading,
    this.lastReadingAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'account_no': accountNo,
      'name': name,
      'address': address,
      'type': type,
      'status': status,
      'meter_serial': meterSerial,
      'last_reading': lastReading,
      'last_reading_at': lastReadingAt?.toIso8601String(),
    };
  }

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        accountNo: m['account_no'],
        name: m['name'] ?? '',
        address: m['address'] ?? '',
        type: m['type'] ?? 'Residential',
        status: m['status'] ?? 'Active',
        meterSerial: m['meter_serial'] ?? '',
        lastReading: m['last_reading'],
        lastReadingAt: m['last_reading_at'] != null
            ? DateTime.parse(m['last_reading_at'])
            : null,
      );
}
