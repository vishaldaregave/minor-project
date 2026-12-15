import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/veriqo_theme.dart';
import '../../widgets/declaration_row.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/verdict_header.dart';

class InspectionDetailsScreen extends StatelessWidget {
  const InspectionDetailsScreen({super.key, required this.inspection});

  final Map<String, dynamic> inspection;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isCompliant = inspection['is_compliant'] == true;
    final productName = _text(inspection['product_name'], fallback: 'Unnamed product');
    final manufacturer = _text(inspection['manufacturer'], fallback: '');
    final inspectedAt = _dateTime(inspection['inspected_at']);
    final missingList = _parseList(inspection['missing_information']);
    final issueList = _parseList(inspection['possible_issues']);

    final StatusKind verdictKind = isCompliant
        ? StatusKind.compliant
        : issueList.isNotEmpty
            ? StatusKind.violation
            : StatusKind.needsReview;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inspection Report'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_rounded, color: c.ink),
        ),
        actions: [
          IconButton(
            tooltip: 'Export summary',
            onPressed: () {
              final summary =
                  'VERIQO Audit: $productName | ${isCompliant ? "Compliant" : "Violation"} | '
                  'MRP: ${_text(inspection['mrp'])} | Net Qty: ${_text(inspection['net_quantity'])}';
              Clipboard.setData(ClipboardData(text: summary));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report summary copied to clipboard.')),
              );
            },
            icon: Icon(Icons.ios_share_outlined, color: c.ink2),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                VerdictHeader(
                  verdictTitle: isCompliant ? 'Compliant' : 'Violations Found',
                  statusLabel: isCompliant ? 'Compliant' : 'Violation',
                  statusKind: verdictKind,
                  productName: productName,
                  manufacturer: manufacturer.isNotEmpty ? manufacturer : null,
                  timestampLabel: 'Inspected ${_formatDateTime(inspectedAt)}',
                ),

                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Declaration Checklist',
                  subtitle: 'Legal Metrology (Packaged Commodities) Rules, 2011',
                ),
                const SizedBox(height: AppSpacing.sm),

                VeriqoPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      DeclarationRow(label: 'Maximum Retail Price (MRP)', value: _text(inspection['mrp'])),
                      Divider(height: 1, color: c.hairline),
                      DeclarationRow(label: 'Net Quantity', value: _text(inspection['net_quantity'])),
                      Divider(height: 1, color: c.hairline),
                      DeclarationRow(label: 'Manufacturer / Packer', value: _text(inspection['manufacturer'])),
                      Divider(height: 1, color: c.hairline),
                      DeclarationRow(label: 'Registered Address', value: _text(inspection['address'])),
                      Divider(height: 1, color: c.hairline),
                      DeclarationRow(label: 'Month & Year of Packing', value: _text(inspection['packing_date'])),
                      Divider(height: 1, color: c.hairline),
                      DeclarationRow(label: 'Customer Care Details', value: _text(inspection['customer_care'])),
                    ],
                  ),
                ),

                if (missingList.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const SectionHeader(title: 'Missing Declarations'),
                  const SizedBox(height: AppSpacing.sm),
                  VeriqoPanel(
                    backgroundColor: c.needsReviewContainer.withValues(alpha: 0.5),
                    borderColor: c.needsReview.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < missingList.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.sm),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: StatusGlyph(
                                  kind: StatusKind.needsReview,
                                  color: c.needsReview,
                                  innerColor: c.needsReviewContainer,
                                  size: 15,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  missingList[i],
                                  style: AppTypography.ui(fontSize: 14, color: c.ink),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                if (issueList.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  SectionHeader(title: 'Possible Issues (${issueList.length})'),
                  const SizedBox(height: AppSpacing.sm),
                  VeriqoPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < issueList.length; i++) ...[
                          if (i > 0) Divider(height: AppSpacing.lg, color: c.hairline),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: StatusGlyph(
                                  kind: StatusKind.violation,
                                  color: c.violation,
                                  innerColor: c.surface,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  issueList[i],
                                  style: AppTypography.ui(fontSize: 14, color: c.ink),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Legal Lens & AI Report'),
                const SizedBox(height: AppSpacing.sm),
                VeriqoPanel(
                  backgroundColor: c.sunken,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _displayValue(inspection['ai_report']),
                        style: AppTypography.ui(fontSize: 14, color: c.ink2),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(height: 1, color: c.hairline),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 14, color: c.ink3),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'AI-generated, verify against the label',
                              style: AppTypography.ui(fontSize: 12, color: c.ink3),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Captured Label Image'),
                const SizedBox(height: AppSpacing.sm),
                _ProductImage(imageUrl: _text(inspection['image_url'], fallback: '')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.imageUrl});
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(imageUrl);
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    return VeriqoPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: valid
            ? Image.network(
                imageUrl,
                height: 220,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const _UnavailableImage(),
              )
            : const _UnavailableImage(),
      ),
    );
  }
}

class _UnavailableImage extends StatelessWidget {
  const _UnavailableImage();

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      height: 160,
      width: double.infinity,
      color: c.sunken,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported_outlined, size: 32, color: c.ink3),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Image unavailable',
            style: AppTypography.ui(fontSize: 13, color: c.ink3),
          ),
        ],
      ),
    );
  }
}

String _text(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  final text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

List<String> _parseList(Object? value) {
  if (value == null) return const [];
  Object? resolved = value;
  if (resolved is String) {
    final trimmed = resolved.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
      try {
        resolved = jsonDecode(trimmed);
      } on FormatException {
        return [trimmed];
      }
    } else {
      return [trimmed];
    }
  }
  if (resolved is List) {
    final out = <String>[];
    for (final item in resolved) {
      if (item is Map) {
        final title = item['title']?.toString().trim() ?? '';
        final desc = (item['description'] ?? item['message'] ?? item['issue'] ?? '')
            .toString()
            .trim();
        if (title.isNotEmpty && desc.isNotEmpty) {
          out.add('$title: $desc');
        } else if (title.isNotEmpty) {
          out.add(title);
        } else if (desc.isNotEmpty) {
          out.add(desc);
        }
      } else {
        final s = item.toString().trim();
        if (s.isNotEmpty) out.add(s);
      }
    }
    return out;
  }
  return [resolved.toString()];
}

String _displayValue(Object? value) {
  if (value == null) return 'Not available';
  final list = _parseList(value);
  if (list.isEmpty) return 'Not available';
  return list.join('\n');
}

DateTime? _dateTime(Object? value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal();

String _formatDateTime(DateTime? value) {
  if (value == null) return 'Unavailable';
  final d = value.day.toString().padLeft(2, '0');
  final m = value.month.toString().padLeft(2, '0');
  final h = value.hour.toString().padLeft(2, '0');
  final min = value.minute.toString().padLeft(2, '0');
  return '$d/$m/${value.year} $h:$min';
}
