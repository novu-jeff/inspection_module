import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:http/http.dart' as http;

import '../models/reading.dart';
import '../models/meter_info.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _database;
  static const String _concessionairesUrl =
      'http://38.226.41.4:8081/concessionaires.json';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final path = join(docsDir.path, 'novusurge.db');

    return await openDatabase(
      path,
      version: 15, // 🔥 BUMP VERSION - Add remarks + image sync tracking
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ============================
  // CREATE TABLES
  // ============================
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE readings(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_no TEXT NOT NULL,
        previous_reading INTEGER NOT NULL,
        present_reading INTEGER NOT NULL,
        consumption INTEGER,
        created_at TEXT,
        device_id TEXT,
        technician_id TEXT,
        reference_no TEXT,
        synced INTEGER DEFAULT 0,
        latitude REAL,
        longitude REAL,
        image_path TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE meter_info (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_no TEXT,
        meter_brand TEXT,
        meter_type TEXT,
        meter_form TEXT,
        meter_serial TEXT,
        wire TEXT,
        meter_class TEXT,
        erc_seal INTEGER,
        latitude REAL,
        longitude REAL,
        image_path TEXT,
        image_synced INTEGER DEFAULT 0,
        device_id TEXT,
        remarks TEXT,

        reference_no TEXT,
        synced INTEGER DEFAULT 0,
        created_at TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE concessionaires (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_no TEXT UNIQUE,
        bill_month INTEGER,
        billing_from TEXT,
        billing_to TEXT,
        previous_reading INTEGER,
        present_reading INTEGER,
        consumption INTEGER,
        penalty REAL,
        unpaid REAL,
        arrears REAL,
        current_bill REAL,
        amount_paid REAL,
        date_paid TEXT,
        due_date TEXT,
        payment_reference_no TEXT,
        advance_payment REAL,
        seq INTEGER,
        name TEXT,
        address TEXT,
        zone TEXT,
        barangay TEXT,
        rover_book_no TEXT,
        type TEXT,
        status TEXT,
        meter_number TEXT,
        meter_brand TEXT,
        meter_serial TEXT,
        meter_type TEXT,
        meter_form TEXT,
        wire TEXT,
        meter_class TEXT
      );

    ''');

    // Concessionaires are imported manually via Settings.
  }

  // ============================
  // MIGRATIONS
  // ============================
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 8) {
      // Add new meter fields to concessionaires table
      try {
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_type TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_form TEXT");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN wire TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_class TEXT");
        print("Migration: Added meter fields to concessionaires table");
      } catch (e) {
        // Columns might already exist, ignore error
        print("Migration note: $e");
      }
    }

    if (oldVersion < 9) {
      // Add billing and additional data fields to concessionaires table
      try {
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN bill_month INTEGER");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN billing_from TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN billing_to TEXT");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN previous_reading INTEGER");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN present_reading INTEGER");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN consumption INTEGER");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN penalty REAL");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN unpaid REAL");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN arrears REAL");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN current_bill REAL");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN amount_paid REAL");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN date_paid TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN due_date TEXT");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN payment_reference_no TEXT");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN advance_payment REAL");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN seq INTEGER");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN meter_number TEXT");
        print("Migration: Added billing fields to concessionaires table");
      } catch (e) {
        // Columns might already exist, ignore error
        print("Migration note: $e");
      }
    }

    if (oldVersion < 11) {
      // Ensure base concessionaires columns exist
      try {
        await db.execute("ALTER TABLE concessionaires ADD COLUMN zone TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN barangay TEXT");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN rover_book_no TEXT");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN address TEXT");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN type TEXT");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN status TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_brand TEXT");
        await db.execute(
            "ALTER TABLE concessionaires ADD COLUMN meter_serial TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_type TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_form TEXT");
        await db.execute("ALTER TABLE concessionaires ADD COLUMN wire TEXT");
        await db
            .execute("ALTER TABLE concessionaires ADD COLUMN meter_class TEXT");
        print("Migration: Ensured base concessionaires columns exist");
      } catch (e) {
        // Columns might already exist, ignore error
        print("Migration note: $e");
      }
    }

    if (oldVersion < 12) {
      // Add device_id to meter_info for inspector tracking
      try {
        await db.execute("ALTER TABLE meter_info ADD COLUMN device_id TEXT");
        print("Migration: Added device_id to meter_info");
      } catch (e) {
        print("Migration note: $e");
      }
    }

    if (oldVersion < 15) {
      try {
        await db.execute("ALTER TABLE meter_info ADD COLUMN remarks TEXT");
        print("Migration: Added remarks to meter_info");
      } catch (e) {
        print("Migration note: $e");
      }

      try {
        await db
            .execute("ALTER TABLE meter_info ADD COLUMN image_synced INTEGER");
        await db.execute(
          "UPDATE meter_info SET image_synced = CASE WHEN image_path IS NULL OR image_path = '' THEN 1 ELSE 0 END",
        );
        print("Migration: Added image_synced to meter_info");
      } catch (e) {
        print("Migration note: $e");
      }
    }

    // Concessionaires are imported manually via Settings.
  }

  // ============================
  // JSON IMPORT (SAFE)
  // ============================
  Future<int> _importConcessionairesFromJson(DatabaseExecutor db) async {
    final raw = await _fetchConcessionairesJson();
    // JSON does not support NaN; normalize to null before decoding.
    final sanitizedRaw = raw.replaceAll(RegExp(r'\bNaN\b'), 'null');
    final List<dynamic> list = jsonDecode(sanitizedRaw);

    int imported = 0;
    int skipped = 0;

      for (var item in list) {
        // ✅ SKIP HEADER ROW (contains "=============")
        final accountNoRaw =
            item['account_no.'] ?? item['account_no'] ?? item['acct_no'] ?? '';
        if (accountNoRaw.toString().contains('=') ||
            accountNoRaw.toString().isEmpty) {
          skipped++;
          continue;
        }

        final accountNo = accountNoRaw.toString().trim();

        final name =
            (item['name'] ?? item['payor_name'] ?? '').toString().trim();
        if (name.isEmpty || name.contains('=')) {
          skipped++;
          continue;
        }

        // ✅ HANDLE FIELD NAME VARIATIONS
        final roverBookRaw =
            item['rover_book_no.'] ?? item['rover_book_no'] ?? '';
        final roverBook = roverBookRaw.toString().trim();

        final zone = _extractZoneFromRover(roverBook);
        final barangay = _extractBarangayFromRover(roverBook);

        // ✅ USE ACTUAL ADDRESS FROM JSON (preserve original)
        final addressRaw = item['address'] ?? '';
        final address = addressRaw.toString().trim().isNotEmpty &&
                addressRaw.toString().trim().toLowerCase() != 'nan'
            ? addressRaw.toString().trim()
            : ''; // Keep empty if not available, don't construct fake address

        // ✅ HANDLE METER SERIAL (meter_number vs meter_serial)
        final meterSerialRaw =
            item['meter_number'] ?? item['meter_serial'] ?? '';
        final meterSerial = _safeStringValue(meterSerialRaw);
        final meterNumber = _safeStringValue(item['meter_number']);

        // ✅ HANDLE METER BRAND (preserve original value, normalize only if needed)
        final meterBrandRaw = _safeStringValue(item['meter_brand']);
        final meterBrand = meterBrandRaw.isNotEmpty
            ? meterBrandRaw
            : ''; // Keep empty if NaN/null, don't force "Others"

        // ✅ HANDLE METER TYPE (preserve original value)
        final meterType = _safeStringValue(item['meter_type']);

        // ✅ HANDLE METER FORM (preserve original value, normalize only if needed)
        final meterFormRaw = _safeStringValue(item['meter_form']);
        final meterForm = meterFormRaw.isNotEmpty
            ? meterFormRaw
            : ''; // Keep empty if NaN/null

        // ✅ HANDLE WIRE (convert number to string format, preserve original)
        final wireRaw = item['wire'];
        final wire = _normalizeWirePreserve(wireRaw);

        // ✅ HANDLE CLASS (convert number to string format, preserve original)
        final classRaw = item['class'];
        final meterClass = _normalizeMeterClassPreserve(classRaw);

        // ✅ BILLING AND PAYMENT FIELDS (preserve original values)
        final billMonth = _safeNumValue(item['bill_month']);
        final billingFrom = _safeStringValue(item['billing_from']);
        final billingTo = _safeStringValue(item['billing_to']);
        final previousReading = _safeNumValue(item['previous_reading']);
        final presentReading = _safeNumValue(item['present_reading']);
        final consumption = _safeNumValue(item['consumption']);
        final penalty = _safeNumValue(item['penalty']);
        final unpaid = _safeNumValue(item['unpaid']);
        final arrears = _safeNumValue(item['arrears']);
        final currentBill = _safeNumValue(item['current_bill']);
        final amountPaid = _safeNumValue(item['amount_paid']);
        final datePaid = _safeStringValue(item['date_paid']);
        final dueDate = _safeStringValue(item['due_date']);
        final paymentReferenceNo = _safeStringValue(
            item['payment_reference_no.'] ?? item['payment_reference_no']);
        final advancePayment = _safeNumValue(item['advance_payment']);
        final seq = _safeNumValue(item['seq.'] ?? item['seq']);

        await db.insert(
          'concessionaires',
          {
            'account_no': accountNo,
            'bill_month': billMonth,
            'billing_from': billingFrom,
            'billing_to': billingTo,
            'previous_reading': previousReading,
            'present_reading': presentReading,
            'consumption': consumption,
            'penalty': penalty,
            'unpaid': unpaid,
            'arrears': arrears,
            'current_bill': currentBill,
            'amount_paid': amountPaid,
            'date_paid': datePaid,
            'due_date': dueDate,
            'payment_reference_no': paymentReferenceNo,
            'advance_payment': advancePayment,
            'seq': seq,
            'name': name,
            'zone': zone,
            'barangay': barangay,
            'rover_book_no': roverBook,
            'address': address,
            'type': _inferType(name),
            'status': 'Active',
            'meter_number': meterNumber,
            'meter_brand': meterBrand,
            'meter_serial': meterSerial,
            'meter_type': meterType,
            'meter_form': meterForm,
            'wire': wire,
            'meter_class': meterClass,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        imported++;
      }

    print(
        "Concessionaire import completed: $imported imported, $skipped skipped");
    return imported;
  }

  // ✅ SAFE VALUE EXTRACTION (handles NaN, null, empty)
  String _safeStringValue(dynamic value) {
    if (value == null) return '';
    final str = value.toString().trim();
    if (str.isEmpty) return '';
    // Handle NaN in various formats (null, "NaN", "nan", "null")
    if (str.toLowerCase() == 'nan' ||
        str.toLowerCase() == 'null' ||
        str == 'NaN' ||
        str == 'NULL') return '';
    if (str.contains('=')) return '';
    return str;
  }

  // ✅ SAFE NUMERIC EXTRACTION (handles NaN, null, empty)
  num? _safeNumValue(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      if (value.isNaN) return null;
      return value;
    }
    final str = value.toString().trim();
    if (str.isEmpty) return null;
    if (str.toLowerCase() == 'nan' ||
        str.toLowerCase() == 'null' ||
        str == 'NaN' ||
        str == 'NULL' ||
        str.contains('=')) {
      return null;
    }
    return num.tryParse(str);
  }

  // ✅ NORMALIZE WIRE (preserve original values, convert numbers)
  String _normalizeWirePreserve(dynamic wire) {
    if (wire == null) return '';

    final wireStr = wire.toString().trim();
    if (wireStr.isEmpty ||
        wireStr.toLowerCase() == 'nan' ||
        wireStr.contains('=')) {
      return '';
    }

    // If it's a number, convert to "XW" format
    final wireNum = int.tryParse(wireStr);
    if (wireNum != null) {
      if (wireNum == 2) return '2W';
      if (wireNum == 3) return '3W';
      if (wireNum == 4) return '4W';
      return wireNum.toString() + 'W'; // Preserve other numbers
    }

    // If it's already a string, return as-is
    return wireStr;
  }

  // ✅ NORMALIZE METER CLASS (preserve original values, convert numbers)
  String _normalizeMeterClassPreserve(dynamic classValue) {
    if (classValue == null) return '';

    final classStr = classValue.toString().trim();
    if (classStr.isEmpty ||
        classStr.toLowerCase() == 'nan' ||
        classStr.contains('=')) {
      return '';
    }

    // If it's a number, convert to "Class X" format
    final classNum = int.tryParse(classStr);
    if (classNum != null) {
      if (classNum == 15) return 'Class 15';
      if (classNum == 20) return 'Class 20';
      if (classNum == 30) return 'Class 30';
      if (classNum == 200) return 'Class 200';
      if (classNum == 320) return 'Class 320';
      return 'Class $classNum'; // Preserve other numbers
    }

    // If it's already a string, return as-is
    return classStr;
  }

  // ============================
  // HELPERS
  // ============================

  String _inferType(String? name) {
    if (name == null) return "Residential";
    final upper = name.toUpperCase();
    if (upper.contains("STORE") ||
        upper.contains("TRADING") ||
        upper.contains("COMMERCIAL")) {
      return "Commercial";
    }
    return "Residential";
  }

  String _extractZoneFromRover(String rover) {
    // Example formats:
    // SR-02-SANISIDRO
    // 02-SANISIDRO
    final parts = rover.split('-');
    for (final p in parts) {
      if (RegExp(r'^\d{2}$').hasMatch(p)) {
        return p;
      }
    }
    return '';
  }

  String _extractBarangayFromRover(String rover) {
    final parts = rover.split('-');
    if (parts.isNotEmpty) {
      return parts.last.replaceAll('_', ' ').toUpperCase();
    }
    return 'UNKNOWN';
  }

  // ============================
  // SEARCH (MULTI)
  // ============================
  Future<List<Map<String, dynamic>>> searchConcessionaireMulti(
      String input) async {
    final db = await database;
    final normalized = input.replaceAll(RegExp(r'[^0-9]'), '');

    final exact = await db.rawQuery(
      "SELECT * FROM concessionaires WHERE REPLACE(account_no,'-','') = ?",
      [normalized],
    );
    if (exact.isNotEmpty) return exact;

    if (normalized.length >= 4) {
      final last4 = normalized.substring(normalized.length - 4);
      final res = await db.rawQuery(
        "SELECT * FROM concessionaires WHERE substr(REPLACE(account_no,'-',''),-4) = ?",
        [last4],
      );
      if (res.isNotEmpty) return res;
    }

    return await db.rawQuery(
      "SELECT * FROM concessionaires WHERE REPLACE(account_no,'-','') LIKE ?",
      ['%$normalized%'],
    );
  }

  Future<List<Map<String, dynamic>>> searchConcessionaireByMeterSerial(
      String input) async {
    final db = await database;
    final query = input.trim();
    if (query.isEmpty) return [];

    final exact = await db.rawQuery(
      "SELECT * FROM concessionaires WHERE REPLACE(meter_serial,'-','') = ?",
      [query.replaceAll(RegExp(r'[^0-9A-Za-z]'), '')],
    );
    if (exact.isNotEmpty) return exact;

    return await db.rawQuery(
      "SELECT * FROM concessionaires WHERE meter_serial LIKE ?",
      ['%$query%'],
    );
  }

  Future<int> getUnsyncedCount() async {
    final db = await database;
    final result = await db
        .rawQuery('SELECT COUNT(*) as cnt FROM readings WHERE synced = 0');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ============================
// ADMIN / CONFIG TOOLS
// ============================

// Delete only concessionaires (SAFE)
  Future<void> clearConcessionaires() async {
    final db = await database;
    await db.delete('concessionaires');
  }

// Re-import concessionaires from remote JSON
  Future<int> reimportConcessionaires() async {
    final db = await database;

    return await db.transaction((txn) async {
      await txn.delete('concessionaires');
      return await _importConcessionairesFromJson(txn);
    });
  }

  Future<String> _fetchConcessionairesJson() async {
    final uri = Uri.parse(_concessionairesUrl);
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception(
          'Failed to fetch concessionaires JSON (${res.statusCode})');
    }
    return utf8.decode(res.bodyBytes);
  }

  // ============================
// METER INFO
// ============================
  Future<int> insertMeterInfo(MeterInfo info) async {
    final db = await database;
    return await db.insert('meter_info', info.toMap());
  }

  // Get latest meter info by account number
  Future<MeterInfo?> getLatestMeterInfoByAccount(String accountNo) async {
    final db = await database;
    final rows = await db.query(
      'meter_info',
      where: 'account_no = ?',
      whereArgs: [accountNo],
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return MeterInfo.fromMap(rows.first);
  }

  // ============================
// READINGS
// ============================
  Future<int> insertReading(Reading r) async {
    final db = await database;
    return await db.insert('readings', r.toMap());
  }

  Future<List<Reading>> getUnsyncedReadings() async {
    final db = await database;
    final rows =
        await db.query('readings', where: 'synced = ?', whereArgs: [0]);

    return rows.map((r) => Reading.fromMap(r)).toList();
  }

  Future<int> markReadingSynced(int id) async {
    final db = await database;
    return await db.update(
      'readings',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Get unsynced inspections
  Future<List<MeterInfo>> getUnsyncedMeterInspections() async {
    final db = await database;
    final rows = await db.query(
      'meter_info',
      where: 'synced = ?',
      whereArgs: [0],
    );
    return rows.map((e) => MeterInfo.fromMap(e)).toList();
  }

  Future<List<MeterInfo>> getMeterInspectionsForResync() async {
    final db = await database;
    final rows = await db.query(
      'meter_info',
      where: "(remarks IS NOT NULL AND remarks != '')"
          " OR LOWER(meter_serial) = ?",
      whereArgs: ['not readable'],
    );
    return rows.map((e) => MeterInfo.fromMap(e)).toList();
  }

  Future<List<MeterInfo>> getMeterInspectionsWithUnsyncedImages() async {
    final db = await database;
    final rows = await db.query(
      'meter_info',
      where:
          "image_path IS NOT NULL AND image_path != '' AND (image_synced IS NULL OR image_synced = 0)",
    );
    return rows.map((e) => MeterInfo.fromMap(e)).toList();
  }

// Mark inspection as synced
  Future<void> markMeterInspectionSynced(int id) async {
    final db = await database;
    await db.update(
      'meter_info',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markMeterInspectionImageSynced(int id) async {
    final db = await database;
    await db.update(
      'meter_info',
      {'image_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getUnsyncedImageCount() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM meter_info
      WHERE image_path IS NOT NULL
        AND image_path != ''
        AND (image_synced IS NULL OR image_synced = 0)
    ''');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ============================
  // REPORTS
  // ============================

  Future<List<Map<String, dynamic>>> getInspectionReports({
    DateTime? startDate,
    DateTime? endDate,
    String? zone,
    String? barangay,
    String? status,
    String? syncStatus,
    String? inspectorEmail,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];

    if (startDate != null) {
      where.add("m.created_at >= ?");
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where.add("m.created_at <= ?");
      args.add(endDate.toIso8601String());
    }
    if (zone != null && zone.isNotEmpty) {
      where.add("c.zone = ?");
      args.add(zone);
    }
    if (barangay != null && barangay.isNotEmpty) {
      where.add("c.barangay = ?");
      args.add(barangay);
    }
    if (status != null && status.isNotEmpty) {
      where.add("c.status = ?");
      args.add(status);
    }
    if (syncStatus != null && syncStatus.isNotEmpty) {
      if (syncStatus.toLowerCase() == 'synced') {
        where.add("m.synced = 1");
      } else if (syncStatus.toLowerCase() == 'unsynced') {
        where.add("m.synced = 0");
      }
    }
    if (inspectorEmail != null && inspectorEmail.isNotEmpty) {
      where.add("m.device_id = ?");
      args.add(inspectorEmail);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final query = '''
      SELECT
        m.id,
        m.account_no,
        m.meter_serial,
        m.meter_brand,
        m.meter_type,
        m.meter_form,
        m.wire,
        m.meter_class,
        m.erc_seal,
        m.latitude,
        m.longitude,
        m.image_path,
        m.image_synced,
        m.device_id,
        m.remarks,
        m.reference_no,
        m.synced,
        m.created_at,
        c.name,
        c.address,
        c.zone,
        c.barangay,
        c.status
      FROM meter_info m
      LEFT JOIN concessionaires c
        ON c.account_no = m.account_no
      $whereClause
      ORDER BY m.created_at DESC
    ''';

    return await db.rawQuery(query, args);
  }

  Future<Map<String, int>> getInspectionReportSummary({
    DateTime? startDate,
    DateTime? endDate,
    String? zone,
    String? barangay,
    String? status,
    String? inspectorEmail,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];

    if (startDate != null) {
      where.add("m.created_at >= ?");
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      where.add("m.created_at <= ?");
      args.add(endDate.toIso8601String());
    }
    if (zone != null && zone.isNotEmpty) {
      where.add("c.zone = ?");
      args.add(zone);
    }
    if (barangay != null && barangay.isNotEmpty) {
      where.add("c.barangay = ?");
      args.add(barangay);
    }
    if (status != null && status.isNotEmpty) {
      where.add("c.status = ?");
      args.add(status);
    }
    if (inspectorEmail != null && inspectorEmail.isNotEmpty) {
      where.add("m.device_id = ?");
      args.add(inspectorEmail);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final query = '''
      SELECT
        COUNT(*) AS total,
        SUM(CASE WHEN m.synced = 1 THEN 1 ELSE 0 END) AS synced,
        SUM(CASE WHEN m.synced = 0 THEN 1 ELSE 0 END) AS unsynced,
        SUM(CASE WHEN m.image_path IS NOT NULL AND m.image_path != '' THEN 1 ELSE 0 END) AS with_photo
      FROM meter_info m
      LEFT JOIN concessionaires c
        ON c.account_no = m.account_no
      $whereClause
    ''';

    final rows = await db.rawQuery(query, args);
    if (rows.isEmpty) {
      return {
        'total': 0,
        'synced': 0,
        'unsynced': 0,
        'with_photo': 0,
      };
    }

    final row = rows.first;
    return {
      'total': (row['total'] as int?) ?? 0,
      'synced': (row['synced'] as int?) ?? 0,
      'unsynced': (row['unsynced'] as int?) ?? 0,
      'with_photo': (row['with_photo'] as int?) ?? 0,
    };
  }

  Future<List<String>> getDistinctZones() async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT zone FROM concessionaires WHERE zone IS NOT NULL AND zone != '' ORDER BY zone",
    );
    return rows
        .map((r) => r['zone']?.toString())
        .whereType<String>()
        .where((z) => z.isNotEmpty)
        .toList();
  }

  Future<List<String>> getDistinctBarangays() async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT barangay FROM concessionaires WHERE barangay IS NOT NULL AND barangay != '' ORDER BY barangay",
    );
    return rows
        .map((r) => r['barangay']?.toString())
        .whereType<String>()
        .where((b) => b.isNotEmpty)
        .toList();
  }

  Future<List<String>> getDistinctStatuses() async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT status FROM concessionaires WHERE status IS NOT NULL AND status != '' ORDER BY status",
    );
    return rows
        .map((r) => r['status']?.toString())
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<List<String>> getDistinctInspectors() async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT device_id FROM meter_info WHERE device_id IS NOT NULL AND device_id != '' ORDER BY device_id",
    );
    return rows
        .map((r) => r['device_id']?.toString())
        .whereType<String>()
        .where((i) => i.isNotEmpty)
        .toList();
  }

  // ============================
  // DROPDOWN DATA FROM DATABASE
  // ============================

  // Get unique meter brands from database (also includes brands from meter_info)
  Future<List<String>> getMeterBrands() async {
    final db = await database;

    // Get brands from concessionaires table
    final concessionaireRows = await db.rawQuery(
      "SELECT DISTINCT meter_brand FROM concessionaires WHERE meter_brand IS NOT NULL AND meter_brand != ''",
    );

    // Get brands from meter_info table (includes user-entered brands)
    final meterInfoRows = await db.rawQuery(
      "SELECT DISTINCT meter_brand FROM meter_info WHERE meter_brand IS NOT NULL AND meter_brand != ''",
    );

    final brands = <String>{};

    // Add brands from concessionaires
    for (var row in concessionaireRows) {
      final brand = row['meter_brand']?.toString().trim();
      if (brand != null && brand.isNotEmpty) {
        brands.add(brand);
      }
    }

    // Add brands from meter_info (includes user-entered new brands)
    for (var row in meterInfoRows) {
      final brand = row['meter_brand']?.toString().trim();
      if (brand != null && brand.isNotEmpty) {
        brands.add(brand);
      }
    }

    final brandList = brands.toList()..sort();
    return brandList;
  }

  // Get unique meter types from database (also includes types from meter_info)
  Future<List<String>> getMeterTypes() async {
    final db = await database;

    // Get types from concessionaires table
    final concessionaireRows = await db.rawQuery(
      "SELECT DISTINCT meter_type FROM concessionaires WHERE meter_type IS NOT NULL AND meter_type != ''",
    );

    // Get types from meter_info table (includes user-entered types)
    final meterInfoRows = await db.rawQuery(
      "SELECT DISTINCT meter_type FROM meter_info WHERE meter_type IS NOT NULL AND meter_type != ''",
    );

    final types = <String>{};

    // Add types from concessionaires
    for (var row in concessionaireRows) {
      final type = row['meter_type']?.toString().trim();
      if (type != null && type.isNotEmpty) {
        types.add(type);
      }
    }

    // Add types from meter_info (includes user-entered new types)
    for (var row in meterInfoRows) {
      final type = row['meter_type']?.toString().trim();
      if (type != null && type.isNotEmpty) {
        types.add(type);
      }
    }

    final typeList = types.toList()..sort();
    return typeList;
  }

  // Get unique meter forms from database (also includes forms from meter_info)
  Future<List<String>> getMeterForms() async {
    final db = await database;

    // Get forms from concessionaires table
    final concessionaireRows = await db.rawQuery(
      "SELECT DISTINCT meter_form FROM concessionaires WHERE meter_form IS NOT NULL AND meter_form != ''",
    );

    // Get forms from meter_info table (includes user-entered forms)
    final meterInfoRows = await db.rawQuery(
      "SELECT DISTINCT meter_form FROM meter_info WHERE meter_form IS NOT NULL AND meter_form != ''",
    );

    final forms = <String>{};

    // Add forms from concessionaires
    for (var row in concessionaireRows) {
      final form = row['meter_form']?.toString().trim();
      if (form != null && form.isNotEmpty) {
        forms.add(form);
      }
    }

    // Add forms from meter_info (includes user-entered new forms)
    for (var row in meterInfoRows) {
      final form = row['meter_form']?.toString().trim();
      if (form != null && form.isNotEmpty) {
        forms.add(form);
      }
    }

    final formList = forms.toList()..sort();
    return formList;
  }

  // Get unique wires from database (also includes wires from meter_info)
  Future<List<String>> getWires() async {
    final db = await database;

    // Get wires from concessionaires table
    final concessionaireRows = await db.rawQuery(
      "SELECT DISTINCT wire FROM concessionaires WHERE wire IS NOT NULL AND wire != ''",
    );

    // Get wires from meter_info table (includes user-entered wires)
    final meterInfoRows = await db.rawQuery(
      "SELECT DISTINCT wire FROM meter_info WHERE wire IS NOT NULL AND wire != ''",
    );

    final wires = <String>{};

    // Add wires from concessionaires
    for (var row in concessionaireRows) {
      final wire = row['wire']?.toString().trim();
      if (wire != null && wire.isNotEmpty) {
        wires.add(wire);
      }
    }

    // Add wires from meter_info (includes user-entered new wires)
    for (var row in meterInfoRows) {
      final wire = row['wire']?.toString().trim();
      if (wire != null && wire.isNotEmpty) {
        wires.add(wire);
      }
    }

    final wireList = wires.toList()..sort();
    return wireList;
  }

  // Get unique meter classes from database (also includes classes from meter_info)
  Future<List<String>> getMeterClasses() async {
    final db = await database;

    // Get classes from concessionaires table
    final concessionaireRows = await db.rawQuery(
      "SELECT DISTINCT meter_class FROM concessionaires WHERE meter_class IS NOT NULL AND meter_class != ''",
    );

    // Get classes from meter_info table (includes user-entered classes)
    final meterInfoRows = await db.rawQuery(
      "SELECT DISTINCT meter_class FROM meter_info WHERE meter_class IS NOT NULL AND meter_class != ''",
    );

    final classes = <String>{};

    // Add classes from concessionaires
    for (var row in concessionaireRows) {
      final cls = row['meter_class']?.toString().trim();
      if (cls != null && cls.isNotEmpty) {
        classes.add(cls);
      }
    }

    // Add classes from meter_info (includes user-entered new classes)
    for (var row in meterInfoRows) {
      final cls = row['meter_class']?.toString().trim();
      if (cls != null && cls.isNotEmpty) {
        classes.add(cls);
      }
    }

    final classList = classes.toList()..sort();
    return classList;
  }
}
