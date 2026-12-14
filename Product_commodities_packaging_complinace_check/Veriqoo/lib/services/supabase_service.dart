import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'compliance_analysis.dart';

class InspectionSummaryCounts {
  const InspectionSummaryCounts({
    required this.total,
    required this.violations,
  });

  final int total;
  final int violations;
}

class SupabaseService {
  static bool isReady = false;

  /// In-memory session cache used when offline or as an immediate fallback.
  static final List<Map<String, dynamic>> localHistory = [];

  static const String _inspectionSelectColumns =
      'product_name, mrp, net_quantity, manufacturer, address, '
      'packing_date, customer_care, ai_report, image_url, inspected_at, '
      'is_compliant, missing_information, possible_issues';

  SupabaseService({SupabaseClient? client})
    : _client = client ?? _resolveClient();

  static SupabaseClient? _resolveClient() {
    if (!isReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  final SupabaseClient? _client;

  bool get isConfigured => _client != null;

  Future<void> testConnection() async {
    if (_client == null) return;
    try {
      await _client.from('supabase_test').insert({
        'message': 'Supabase connection test',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Supabase connection test error: $e');
    }
  }

  Future<void> saveInspectionReport({
    required ComplianceAnalysis analysis,
    required String ocrText,
    XFile? primaryImage,
    String? imageUrl,
    DateTime? inspectedAt,
  }) async {
    String? accessibleImageUrl = imageUrl;
    if (accessibleImageUrl == null && primaryImage != null && _client != null) {
      accessibleImageUrl = await uploadPackagedProductImage(primaryImage);
    }

    final payload = <String, dynamic>{
      'product_name': analysis.productName.trim().isNotEmpty
          ? analysis.productName.trim()
          : 'Unknown Product',
      'mrp': analysis.mrp.trim(),
      'net_quantity': analysis.netQuantity.trim(),
      'manufacturer': analysis.manufacturer.trim(),
      'address': analysis.address.trim(),
      'packing_date': analysis.packingDate.trim(),
      'customer_care': analysis.customerCare.trim(),
      'ai_report': jsonEncode(analysis.toJson()),
      'image_url': accessibleImageUrl,
      'inspected_at': (inspectedAt ?? DateTime.now().toUtc())
          .toIso8601String(),
      'is_compliant': analysis.isCompliant,
      'missing_information': analysis.missingInformation,
      'possible_issues': analysis.possibleIssues
          .map((issue) => issue.toJson())
          .toList(),
    };

    localHistory.insert(0, payload);

    if (_client == null) {
      debugPrint(
        'Supabase is not configured or in offline mode. Inspection saved locally only.',
      );
      return;
    }

    try {
      await _client.from('inspections').insert(payload);
    } catch (e) {
      debugPrint('Failed to save inspection report to Supabase: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> fetchInspections({
    bool violationsOnly = false,
    int limit = 100,
  }) async {
    if (_client == null) {
      return _filterLocalHistory(violationsOnly: violationsOnly, limit: limit);
    }

    try {
      var query = _client.from('inspections').select(_inspectionSelectColumns);
      if (violationsOnly) {
        query = query.eq('is_compliant', false);
      }
      final response = await query
          .order('inspected_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Failed to fetch inspections from Supabase: $e');
      if (localHistory.isNotEmpty) {
        return _filterLocalHistory(
          violationsOnly: violationsOnly,
          limit: limit,
        );
      }
      rethrow;
    }
  }

  Future<InspectionSummaryCounts> fetchSummaryCounts() async {
    if (_client == null) {
      final violations = localHistory
          .where((item) => item['is_compliant'] == false)
          .length;
      return InspectionSummaryCounts(
        total: localHistory.length,
        violations: violations,
      );
    }

    try {
      final results = await Future.wait([
        _client
            .from('inspections')
            .select('product_name')
            .count(CountOption.exact),
        _client
            .from('inspections')
            .select('product_name')
            .eq('is_compliant', false)
            .count(CountOption.exact),
      ]);
      return InspectionSummaryCounts(
        total: results[0].count,
        violations: results[1].count,
      );
    } catch (e) {
      debugPrint('Failed to fetch inspection summary counts: $e');
      final violations = localHistory
          .where((item) => item['is_compliant'] == false)
          .length;
      return InspectionSummaryCounts(
        total: localHistory.length,
        violations: violations,
      );
    }
  }

  List<Map<String, dynamic>> _filterLocalHistory({
    required bool violationsOnly,
    required int limit,
  }) {
    final filtered = violationsOnly
        ? localHistory.where((item) => item['is_compliant'] == false)
        : localHistory;
    return filtered.take(limit).toList();
  }

  Future<String?> uploadPackagedProductImage(XFile image) async {
    if (_client == null) return null;
    try {
      final bytes = await image.readAsBytes();
      final rawName = image.name.trim();
      final extension = rawName.contains('.')
          ? rawName.split('.').last.toLowerCase()
          : 'jpg';
      final contentType = extension == 'png' ? 'image/png' : 'image/jpeg';
      final path =
          'inspections/${DateTime.now().millisecondsSinceEpoch}_$rawName';

      for (final bucket in const ['packaged_products', 'inspection-images']) {
        try {
          await _client.storage.from(bucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: true,
            ),
          );
          return _client.storage.from(bucket).getPublicUrl(path);
        } on StorageException catch (e) {
          debugPrint('Storage upload failed for bucket "$bucket": $e');
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error uploading image to Supabase Storage: $e');
      return null;
    }
  }
}
