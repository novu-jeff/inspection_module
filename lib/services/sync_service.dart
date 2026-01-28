import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/db_helper.dart';
import 'package:path/path.dart';
import '../services/session.dart';
import '../models/meter_info.dart';

class SyncSummary {
  final int inspectionsSent;
  final int imagesAttempted;
  final int imagesUploaded;
  final int imagesFailed;
  final String? firstImageError;

  const SyncSummary({
    required this.inspectionsSent,
    required this.imagesAttempted,
    required this.imagesUploaded,
    required this.imagesFailed,
    this.firstImageError,
  });

  bool get hasWork => inspectionsSent > 0 || imagesAttempted > 0;
}

class ImageSyncSummary {
  final int imagesAttempted;
  final int imagesUploaded;
  final int imagesFailed;
  final String? firstError;

  const ImageSyncSummary({
    required this.imagesAttempted,
    required this.imagesUploaded,
    required this.imagesFailed,
    this.firstError,
  });

  bool get hasWork => imagesAttempted > 0;
}

class SyncService {
  static const String endpoint = 'http://38.226.41.4:8081/api/sync/inspections';
  static const String imageEndpoint =
      'http://38.226.41.4:8081/api/sync/inspection-image';
  static const String _notReadableLabel = 'Not readable';

  static const String endpoint_stg =
      'http://38.226.41.4:8081/api/staging/sync/inspections';
  static const String imageEndpoint_stg =
      'http://38.226.41.4:8081/api/staging/sync/inspection-image';

  static List<Map<String, dynamic>> _buildInspectionPayload(
    List<MeterInfo> inspections,
  ) {
    return inspections.map((m) {
      final serialNotReadable =
          m.meterSerial.trim().toLowerCase() == _notReadableLabel.toLowerCase();
      return {
        'account_no': m.accountNo, // optional for now
        'reference_no': m.referenceNo,
        'meter_brand': m.meterBrand,
        'meter_type': m.meterType,
        'meter_form': m.meterForm,
        'meter_serial': m.meterSerial,
        'meter_serial_not_readable': serialNotReadable ? 1 : 0,
        'wire': m.wire,
        'meter_class': m.meterClass,
        'erc_seal': m.ercSeal,
        'latitude': m.latitude,
        'longitude': m.longitude,
        'device_id': m.deviceId ?? Session.technicianEmail,
        'created_at_mobile': m.createdAt,
        'remarks': m.remarks,
      };
    }).toList();
  }

  static Future<void> uploadInspectionImage(
    String referenceNo,
    String imagePath,
  ) async {
    final uri = Uri.parse(imageEndpoint);

    final request = http.MultipartRequest('POST', uri)
      ..fields['reference_no'] = referenceNo
      ..files.add(
        await http.MultipartFile.fromPath(
          'image',
          imagePath,
          filename: basename(imagePath),
        ),
      );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      throw Exception(
        'Image upload failed (${response.statusCode}): ${body.isEmpty ? 'No response body' : body}',
      );
    }
  }

  static Future<SyncSummary> syncMeterInspections() async {
    final db = DBHelper();
    final inspections = await db.getUnsyncedMeterInspections();
    final inspectionsWithImagesPending =
        await db.getMeterInspectionsWithUnsyncedImages();

    var inspectionsSent = 0;
    if (inspections.isNotEmpty) {
      inspectionsSent = inspections.length;
      final payload = {
        'inspections': _buildInspectionPayload(inspections),
      };

      final res = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        for (final m in inspections) {
          await db.markMeterInspectionSynced(m.id!);
        }
      } else {
        throw Exception('Sync failed: ${res.body}');
      }
    }

    final imageCandidatesMap = <String, MeterInfo>{};
    void addCandidate(MeterInfo m) {
      final key = (m.id != null) ? 'id:${m.id}' : 'ref:${m.referenceNo}';
      imageCandidatesMap[key] = m;
    }

    for (final m in inspections) {
      addCandidate(m);
    }
    for (final m in inspectionsWithImagesPending) {
      addCandidate(m);
    }

    var imagesAttempted = 0;
    var imagesUploaded = 0;
    var imagesFailed = 0;
    String? firstImageError;
    for (final m in imageCandidatesMap.values) {
      if (m.imagePath != null && m.imagePath!.isNotEmpty) {
        imagesAttempted++;
        try {
          await uploadInspectionImage(
            m.referenceNo,
            m.imagePath!,
          );
          await db.markMeterInspectionImageSynced(m.id!);
          imagesUploaded++;
        } catch (e) {
          // Image upload failed — inspection already synced
          // Image can retry later
          imagesFailed++;
          firstImageError ??= e.toString();
        }
      }
    }

    return SyncSummary(
      inspectionsSent: inspectionsSent,
      imagesAttempted: imagesAttempted,
      imagesUploaded: imagesUploaded,
      imagesFailed: imagesFailed,
      firstImageError: firstImageError,
    );
  }

  static Future<ImageSyncSummary> syncPendingImages() async {
    final db = DBHelper();
    final inspectionsWithImagesPending =
        await db.getMeterInspectionsWithUnsyncedImages();

    if (inspectionsWithImagesPending.isEmpty) {
      return const ImageSyncSummary(
        imagesAttempted: 0,
        imagesUploaded: 0,
        imagesFailed: 0,
        firstError: null,
      );
    }

    var imagesAttempted = 0;
    var imagesUploaded = 0;
    var imagesFailed = 0;
    String? firstError;
    for (final m in inspectionsWithImagesPending) {
      if (m.imagePath != null && m.imagePath!.isNotEmpty) {
        imagesAttempted++;
        try {
          await uploadInspectionImage(
            m.referenceNo,
            m.imagePath!,
          );
          await db.markMeterInspectionImageSynced(m.id!);
          imagesUploaded++;
        } catch (e) {
          // Image upload failed — keep pending
          imagesFailed++;
          firstError ??= e.toString();
        }
      }
    }

    return ImageSyncSummary(
      imagesAttempted: imagesAttempted,
      imagesUploaded: imagesUploaded,
      imagesFailed: imagesFailed,
      firstError: firstError,
    );
  }

  static Future<int> resyncInspectionData() async {
    final db = DBHelper();
    final inspections = await db.getMeterInspectionsForResync();

    if (inspections.isEmpty) {
      return 0;
    }

    final payload = {
      'inspections': _buildInspectionPayload(inspections),
    };

    final res = await http.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(payload),
    );

    if (res.statusCode != 200) {
      throw Exception('Resync failed: ${res.body}');
    }

    return inspections.length;
  }
}
