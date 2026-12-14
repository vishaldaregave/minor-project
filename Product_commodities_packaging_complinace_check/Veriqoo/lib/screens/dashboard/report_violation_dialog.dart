import 'package:flutter/material.dart';
import 'package:flutter_application_1/services/compliance_analysis.dart';
import 'package:flutter_application_1/services/consumer_issue_api_service.dart';
import '../../theme/veriqo_theme.dart';
import '../../widgets/status_chip.dart';

/// Modal dialog allowing consumers to report Legal Metrology violations to the backend.
class ReportViolationDialog extends StatefulWidget {
  final ComplianceAnalysis analysis;
  final String? inspectionId;
  final String ocrText;
  final ConsumerIssueApiService? apiService;

  const ReportViolationDialog({
    super.key,
    required this.analysis,
    this.inspectionId,
    required this.ocrText,
    this.apiService,
  });

  @override
  State<ReportViolationDialog> createState() => _ReportViolationDialogState();
}

class _ReportViolationDialogState extends State<ReportViolationDialog> {
  late final ConsumerIssueApiService _apiService;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  String? _activeInspectionId;
  String _selectedIssueType = 'MISLEADING_LABEL';
  bool _isSubmitting = false;
  String? _errorMessage;
  ConsumerIssueReport? _submittedReport;

  static const Map<String, String> _issueTypeLabels = {
    'MISLEADING_LABEL': 'Misleading Label / Deceptive Packaging',
    'PRICE_TAMPERING': 'Price Tampering / Dual MRP',
    'WEIGHT_SHORTAGE': 'Weight Shortage / Net Quantity Mismatch',
    'EXPIRED_PRODUCT': 'Expired Product / Outdated Stock',
    'MISSING_MANDATORY_INFO': 'Missing Mandatory Declarations (Rule 6)',
    'OTHER': 'Other Legal Metrology Violation',
  };

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ConsumerIssueApiService();
    _activeInspectionId = widget.inspectionId;

    if (widget.analysis.possibleIssues.isNotEmpty) {
      final firstIssue = widget.analysis.possibleIssues.first.title.toLowerCase();
      if (firstIssue.contains('mrp') || firstIssue.contains('price')) {
        _selectedIssueType = 'PRICE_TAMPERING';
      } else if (firstIssue.contains('weight') || firstIssue.contains('quantity')) {
        _selectedIssueType = 'WEIGHT_SHORTAGE';
      } else if (firstIssue.contains('date') || firstIssue.contains('expire')) {
        _selectedIssueType = 'EXPIRED_PRODUCT';
      } else {
        _selectedIssueType = 'MISLEADING_LABEL';
      }
    } else if (widget.analysis.missingInformation.isNotEmpty) {
      _selectedIssueType = 'MISSING_MANDATORY_INFO';
    }

    final pName = widget.analysis.productName.isNotEmpty
        ? widget.analysis.productName
        : 'Packaged Commodity';
    _titleController = TextEditingController(text: 'Violation on $pName');

    final descBuffer = StringBuffer();
    if (widget.analysis.possibleIssues.isNotEmpty) {
      descBuffer.writeln('Detected Issues:');
      for (final issue in widget.analysis.possibleIssues) {
        descBuffer.writeln('- ${issue.title}: ${issue.description}');
      }
    }
    if (widget.analysis.missingInformation.isNotEmpty) {
      if (descBuffer.isNotEmpty) descBuffer.writeln();
      descBuffer.writeln('Missing Mandatory Information:');
      for (final item in widget.analysis.missingInformation) {
        descBuffer.writeln('- $item');
      }
    }
    _descriptionController = TextEditingController(
      text: descBuffer.toString().trim(),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty) {
      setState(() => _errorMessage = 'Please provide a short summary title.');
      return;
    }
    if (description.isEmpty) {
      setState(() => _errorMessage = 'Please describe the observed violation.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      String targetInspectionId = _activeInspectionId ?? '';
      if (targetInspectionId.isEmpty) {
        targetInspectionId = await _apiService.ensureInspectionSession(
          productName: widget.analysis.productName.isNotEmpty
              ? widget.analysis.productName
              : 'Unknown Product',
          metadata: {
            'product_name': widget.analysis.productName,
            'mrp': widget.analysis.mrp,
            'net_quantity': widget.analysis.netQuantity,
            'manufacturer': widget.analysis.manufacturer,
            'address': widget.analysis.address,
            'packing_date': widget.analysis.packingDate,
            'customer_care': widget.analysis.customerCare,
            'missing_information': widget.analysis.missingInformation,
            'violations_count': widget.analysis.possibleIssues.length,
            'ocr_snippet': widget.ocrText.length > 300
                ? widget.ocrText.substring(0, 300)
                : widget.ocrText,
          },
        );
        _activeInspectionId = targetInspectionId;
      }

      final report = await _apiService.submitIssue(
        inspectionId: targetInspectionId,
        issueType: _selectedIssueType,
        title: title,
        description: description,
      );

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submittedReport = report;
      });
    } on ConsumerIssueApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (e.code == 'DUPLICATE_CONSUMER_ISSUE') {
          _errorMessage =
              'Duplicate Complaint: A complaint for this issue type has already been submitted for this product.';
        } else if (e.statusCode == 401) {
          _errorMessage = 'Authentication required. Please sign in to file a complaint.';
        } else if (e.code == 'NETWORK_ERROR') {
          _errorMessage =
              'Network Error: Unable to reach the Veriqoo compliance server. Please check your connection.';
        } else {
          _errorMessage = e.message;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'An unexpected error occurred: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: c.hairline),
      ),
      backgroundColor: c.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: _submittedReport != null
              ? _buildSuccessView(context, _submittedReport!)
              : _buildFormView(context),
        ),
      ),
    );
  }

  Widget _buildFormView(BuildContext context) {
    final c = context.appColors;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.violationContainer,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Icon(Icons.gavel_outlined, color: c.violation, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Report Violation',
                      style: AppTypography.display(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Legal Metrology Department Complaint',
                      style: AppTypography.ui(fontSize: 12.5, color: c.ink3),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: c.ink2),
                onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          if (_errorMessage != null) ...[
            Container(
              key: const Key('report_error_banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: c.violationContainer,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: c.violation.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusGlyph(
                    kind: StatusKind.violation,
                    color: c.violation,
                    innerColor: c.violationContainer,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        color: c.onViolationContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          Text(
            'Target Product: ${widget.analysis.productName.isNotEmpty ? widget.analysis.productName : "Packaged Commodity"}',
            style: AppTypography.ui(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: c.ink2,
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            'Violation Category',
            style: AppTypography.ui(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            key: const Key('issue_type_dropdown'),
            isExpanded: true,
            initialValue: _selectedIssueType,
            items: _issueTypeLabels.entries
                .map(
                  (e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(
                      e.value,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(fontSize: 13.5, color: c.ink),
                    ),
                  ),
                )
                .toList(),
            onChanged: _isSubmitting
                ? null
                : (v) => setState(() => _selectedIssueType = v ?? 'MISLEADING_LABEL'),
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            'Summary Title',
            style: AppTypography.ui(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            key: const Key('issue_title_input'),
            controller: _titleController,
            enabled: !_isSubmitting,
            style: AppTypography.ui(fontSize: 14, color: c.ink),
            decoration: const InputDecoration(
              hintText: 'e.g. Missing MRP on packaged snack',
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            'Detailed Description',
            style: AppTypography.ui(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            key: const Key('issue_description_input'),
            controller: _descriptionController,
            enabled: !_isSubmitting,
            maxLines: 4,
            style: AppTypography.ui(fontSize: 14, color: c.ink),
            decoration: const InputDecoration(
              hintText: 'Explain the non-compliance observed on the packaging...',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              TextButton(
                onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                key: const Key('submit_complaint_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: c.violation,
                  foregroundColor: c.onViolationSolid,
                ),
                onPressed: _isSubmitting ? null : _handleSubmit,
                icon: _isSubmitting
                    ? SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onViolationSolid,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_isSubmitting ? 'Submitting...' : 'Submit Complaint'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, ConsumerIssueReport report) {
    final c = context.appColors;
    final isVerified = report.jurisdictionVerified;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: c.compliantContainer,
            shape: BoxShape.circle,
          ),
          child: StatusGlyph(
            kind: StatusKind.compliant,
            color: c.compliant,
            innerColor: c.compliantContainer,
            size: 36,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Complaint Filed Successfully',
          textAlign: TextAlign.center,
          style: AppTypography.display(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: c.ink,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Reference ID: ${report.id}',
          key: const Key('complaint_reference_id'),
          style: AppTypography.mono(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: c.ink2,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        StatusChip(
          label: 'Status: ${report.status}',
          kind: StatusKind.info,
          compact: true,
        ),
        const SizedBox(height: AppSpacing.lg),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isVerified ? c.compliantContainer : c.sunken,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(
              color: isVerified ? c.compliant.withValues(alpha: 0.35) : c.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusGlyph(
                    kind: isVerified ? StatusKind.compliant : StatusKind.info,
                    color: isVerified ? c.compliant : c.info,
                    innerColor: isVerified ? c.compliantContainer : c.sunken,
                    size: 16,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      isVerified
                          ? 'Jurisdiction Verified'
                          : 'Jurisdiction Pending Verification',
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isVerified ? c.onCompliantContainer : c.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                isVerified
                    ? 'Routed to ${report.department} Department (${report.stateCode ?? ""} / ${report.districtCode ?? ""}).'
                    : 'Your complaint has been securely submitted. It will be routed to the appropriate Legal Metrology enforcement queue once retail premises jurisdiction is verified.',
                key: const Key('jurisdiction_status_text'),
                style: AppTypography.ui(
                  fontSize: 12.5,
                  color: isVerified ? c.onCompliantContainer : c.ink2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('dismiss_success_button'),
            onPressed: () => Navigator.of(context).pop(report),
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }
}
