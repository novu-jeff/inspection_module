class QRService {
  // Replace with actual scanner integration; return parsed map
  static Future<Map<String, dynamic>?> scan() async {
    // In real implementation, open QR scanner and return parsed payload
    await Future.delayed(Duration(milliseconds: 300));
    // example returned data
    return {
      'account_no': 'ACCT-123456',
      'meter_serial': 'MTR-000876',
      'last_reading': 1234,
    };
  }
}
