import 'package:flutter/material.dart';
import '../../services/authority_api_service.dart';
import '../../theme/veriqo_theme.dart';
import '../../widgets/officer_tag.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';

class AuthorityCasesScreen extends StatefulWidget {
  final AuthorityApiService? apiService;

  const AuthorityCasesScreen({super.key, this.apiService});

  @override
  State<AuthorityCasesScreen> createState() => _AuthorityCasesScreenState();
}

class _AuthorityCasesScreenState extends State<AuthorityCasesScreen> {
  late final AuthorityApiService _api;
  late Future<List<AuthorityCaseSummary>> _casesFuture;

  String? _statusFilter;
  bool? _assignedFilter;
  bool _myCasesOnly = false;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? AuthorityApiService();
    _loadCases();
  }

  void _loadCases() {
    setState(() {
      _casesFuture = _api.listCases(
        status: _statusFilter,
        assigned: _assignedFilter,
        myCases: _myCasesOnly,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Flexible(
              child: Text(
                'Authority Case Queue',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            OfficerTag(),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadCases,
            icon: Icon(Icons.refresh_outlined, color: c.ink2),
            tooltip: 'Refresh Queue',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: c.brand,
          onRefresh: () async {
            _loadCases();
            await _casesFuture;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              const AuthorityTabStrip(active: AuthoritySection.cases),
              const SizedBox(height: AppSpacing.md),
              _buildFilters(),
              const SizedBox(height: AppSpacing.md),
              _buildCaseList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final c = context.appColors;
    return VeriqoPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<String?>(
            value: _statusFilter,
            hint: Text('All Statuses', style: AppTypography.ui(fontSize: 13, color: c.ink2)),
            underline: const SizedBox(),
            items: [
              DropdownMenuItem(value: null, child: Text('All Statuses', style: AppTypography.ui(fontSize: 13))),
              for (final s in const ['SUBMITTED', 'UNDER_REVIEW', 'ACTION_TAKEN', 'RESOLVED', 'REJECTED'])
                DropdownMenuItem(value: s, child: Text(s, style: AppTypography.mono(fontSize: 12))),
            ],
            onChanged: (val) {
              setState(() => _statusFilter = val);
              _loadCases();
            },
          ),
          DropdownButton<bool?>(
            value: _assignedFilter,
            hint: Text('All Assignments', style: AppTypography.ui(fontSize: 13, color: c.ink2)),
            underline: const SizedBox(),
            items: [
              DropdownMenuItem(value: null, child: Text('All Assignments', style: AppTypography.ui(fontSize: 13))),
              DropdownMenuItem(value: true, child: Text('Assigned', style: AppTypography.ui(fontSize: 13))),
              DropdownMenuItem(value: false, child: Text('Unassigned', style: AppTypography.ui(fontSize: 13))),
            ],
            onChanged: (val) {
              setState(() => _assignedFilter = val);
              _loadCases();
            },
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _myCasesOnly,
                activeColor: c.brand,
                onChanged: (val) {
                  setState(() => _myCasesOnly = val ?? false);
                  _loadCases();
                },
              ),
              Text('My Cases', style: AppTypography.ui(fontSize: 13, color: c.ink2)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCaseList() {
    final c = context.appColors;
    return FutureBuilder<List<AuthorityCaseSummary>>(
      future: _casesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          final err = snapshot.error;
          final isForbidden = err is AuthorityApiException &&
              (err.statusCode == 403 || err.statusCode == 401);
          return ErrorState(
            title: isForbidden ? 'Access Denied' : 'Failed to Load Cases',
            message: err is AuthorityApiException ? err.message : err.toString(),
            icon: isForbidden ? Icons.gpp_bad_outlined : Icons.error_outline_rounded,
            onRetry: _loadCases,
          );
        }

        final cases = snapshot.data ?? [];
        if (cases.isEmpty) {
          return const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No cases found in this jurisdiction queue.',
            message:
                'Complaints submitted by consumers will appear here once verified against your jurisdiction.',
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cases.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) => _buildCaseCard(c, cases[index]),
        );
      },
    );
  }

  Widget _buildCaseCard(AppColors c, AuthorityCaseSummary item) {
    final StatusKind statusKind = switch (item.status) {
      'UNDER_REVIEW' => StatusKind.needsReview,
      'ACTION_TAKEN' => StatusKind.info,
      'RESOLVED' => StatusKind.compliant,
      'REJECTED' => StatusKind.violation,
      _ => StatusKind.info,
    };

    final SeverityLevel priority = switch (item.issueType) {
      'PRICE_TAMPERING' || 'EXPIRED_PRODUCT' => SeverityLevel.critical,
      'WEIGHT_SHORTAGE' || 'MISSING_MANDATORY_INFO' => SeverityLevel.major,
      _ => SeverityLevel.minor,
    };
    final String priorityLabel = switch (priority) {
      SeverityLevel.critical => 'High Priority',
      SeverityLevel.major => 'Medium Priority',
      SeverityLevel.minor => 'Standard',
    };

    final int stepIndex = switch (item.status) {
      'UNDER_REVIEW' => 1,
      'ACTION_TAKEN' || 'RESOLVED' => 2,
      _ => 0,
    };

    final age = _ageLabel(item.createdAt);

    return VeriqoPanel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AuthorityCaseDetailScreen(
                caseId: item.id,
                apiService: _api,
                onStateChanged: _loadCases,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: AppTypography.ui(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    age,
                    style: AppTypography.mono(fontSize: 11.5, color: c.ink3),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusChip(compact: true, label: item.status, kind: statusKind),
                  SeverityBadge(severity: priority, customLabel: priorityLabel),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // STEP PROGRESS: Reported > Under review > Action taken
              _CaseStepProgress(activeStep: stepIndex),

              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: c.hairline),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _metaItem(c, Icons.account_balance_outlined, item.department),
                  _metaItem(
                    c,
                    Icons.location_on_outlined,
                    '${item.stateCode ?? "IN"} / ${item.districtCode ?? "STATEWIDE"}',
                  ),
                  _metaItem(
                    c,
                    item.assignedOfficerId != null ? Icons.person : Icons.person_outline,
                    item.assignedOfficerId != null ? 'Assigned' : 'Unassigned',
                    color: item.assignedOfficerId != null ? c.info : c.ink3,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaItem(AppColors c, IconData icon, String label, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color ?? c.ink3),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.mono(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: color ?? c.ink2,
          ),
        ),
      ],
    );
  }

  String _ageLabel(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt.toLocal());
    if (diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _CaseStepProgress extends StatelessWidget {
  const _CaseStepProgress({required this.activeStep});
  final int activeStep;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const steps = ['Reported', 'Under review', 'Action taken'];

    return Row(
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: i <= activeStep ? c.brand : c.hairline,
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= activeStep ? c.brand : c.sunken,
                  border: Border.all(
                    color: i <= activeStep ? c.brand : c.hairline,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                steps[i],
                style: AppTypography.ui(
                  fontSize: 11.5,
                  fontWeight: i <= activeStep ? FontWeight.w600 : FontWeight.w400,
                  color: i <= activeStep ? c.ink : c.ink3,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class AuthorityCaseDetailScreen extends StatefulWidget {
  final String caseId;
  final AuthorityApiService apiService;
  final VoidCallback? onStateChanged;

  const AuthorityCaseDetailScreen({
    super.key,
    required this.caseId,
    required this.apiService,
    this.onStateChanged,
  });

  @override
  State<AuthorityCaseDetailScreen> createState() => _AuthorityCaseDetailScreenState();
}

class _AuthorityCaseDetailScreenState extends State<AuthorityCaseDetailScreen> {
  late Future<AuthorityCaseDetail> _detailFuture;
  late Future<List<CaseNote>> _notesFuture;
  late Future<List<CaseAuditEvent>> _auditFuture;

  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _resolutionController = TextEditingController();
  bool _isSubmittingNote = false;
  bool _isAssigning = false;
  bool _isTransitioning = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _resolutionController.dispose();
    super.dispose();
  }

  void _loadAll() {
    setState(() {
      _actionError = null;
      _detailFuture = widget.apiService.getCaseDetails(widget.caseId);
      _notesFuture = widget.apiService.listNotes(widget.caseId);
      _auditFuture = widget.apiService.getAuditTimeline(widget.caseId);
    });
  }

  Future<void> _handleSelfAssign(AuthorityCaseDetail caseDetail) async {
    setState(() {
      _isAssigning = true;
      _actionError = null;
    });

    try {
      final isCurrentlyUnassigned = caseDetail.assignedOfficerId == null;
      await widget.apiService.assignOfficer(
        caseId: widget.caseId,
        expectUnassigned: isCurrentlyUnassigned,
        expectedAssignedOfficerId:
            isCurrentlyUnassigned ? null : caseDetail.assignedOfficerId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Successfully assigned case to yourself.')),
      );
      _loadAll();
      widget.onStateChanged?.call();
    } on AuthorityApiException catch (e) {
      setState(() {
        if (e.statusCode == 409) {
          _actionError =
              'Assignment conflict: the case assignment was changed concurrently by another operation. Please review the updated case state.';
        } else {
          _actionError = e.message;
        }
      });
      _loadAll();
    } catch (e) {
      setState(() => _actionError = e.toString());
    } finally {
      if (mounted) setState(() => _isAssigning = false);
    }
  }

  Future<void> _handleAddNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) {
      setState(() => _actionError = 'Investigation note cannot be empty.');
      return;
    }
    if (text.length > 5000) {
      setState(
        () => _actionError =
            'Investigation note exceeds maximum length of 5000 characters.',
      );
      return;
    }

    setState(() {
      _isSubmittingNote = true;
      _actionError = null;
    });

    try {
      await widget.apiService.addNote(caseId: widget.caseId, noteText: text);
      _noteController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Investigation note recorded.')),
      );
      _loadAll();
    } on AuthorityApiException catch (e) {
      setState(() => _actionError = e.message);
    } catch (e) {
      setState(() => _actionError = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmittingNote = false);
    }
  }

  Future<void> _handleStatusTransition(
    AuthorityCaseDetail caseDetail,
    String targetStatus,
  ) async {
    final resolution = _resolutionController.text.trim();
    final requiresResolution =
        ['ACTION_TAKEN', 'RESOLVED', 'REJECTED'].contains(targetStatus);

    if (requiresResolution && resolution.isEmpty) {
      setState(
        () => _actionError =
            'Resolution notes are required when moving to $targetStatus.',
      );
      return;
    }

    setState(() {
      _isTransitioning = true;
      _actionError = null;
    });

    try {
      await widget.apiService.transitionStatus(
        caseId: widget.caseId,
        newStatus: targetStatus,
        expectedStatus: caseDetail.status,
        resolutionNotes: resolution.isNotEmpty ? resolution : null,
      );

      _resolutionController.clear();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Case status transitioned to $targetStatus.')),
      );
      _loadAll();
      widget.onStateChanged?.call();
    } on AuthorityApiException catch (e) {
      setState(() {
        if (e.statusCode == 409) {
          _actionError =
              'Status conflict: the case status has changed concurrently. Case details have been refreshed.';
        } else {
          _actionError = e.message;
        }
      });
      _loadAll();
    } catch (e) {
      setState(() => _actionError = e.toString());
    } finally {
      if (mounted) setState(() => _isTransitioning = false);
    }
  }

  void _showTransitionDialog(AuthorityCaseDetail caseDetail) {
    _resolutionController.clear();
    final validTargets = _getValidTransitions(caseDetail.status);

    if (validTargets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No status transitions available for terminal status.'),
        ),
      );
      return;
    }

    String selectedTarget = validTargets.first;
    final c = context.appColors;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            'Update Case Status',
            style: AppTypography.ui(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Status: ${caseDetail.status}',
                style: AppTypography.mono(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ink),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Target Status:', style: AppTypography.ui(fontSize: 12.5, color: c.ink2)),
              DropdownButton<String>(
                value: selectedTarget,
                isExpanded: true,
                items: validTargets
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, style: AppTypography.mono(fontSize: 12.5)),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedTarget = val);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Resolution Notes / Action Summary:',
                style: AppTypography.ui(fontSize: 12.5, color: c.ink2),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _resolutionController,
                maxLines: 3,
                style: AppTypography.ui(fontSize: 13.5, color: c.ink),
                decoration: const InputDecoration(
                  hintText: 'Enter regulatory findings or actions taken...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: _isTransitioning
                  ? null
                  : () => _handleStatusTransition(caseDetail, selectedTarget),
              child: _isTransitioning
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: c.onBrand),
                    )
                  : const Text('Apply Transition'),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _getValidTransitions(String currentStatus) {
    switch (currentStatus) {
      case 'SUBMITTED':
        return ['UNDER_REVIEW', 'REJECTED'];
      case 'UNDER_REVIEW':
        return ['ACTION_TAKEN', 'RESOLVED', 'REJECTED'];
      case 'ACTION_TAKEN':
        return ['RESOLVED', 'REJECTED'];
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Flexible(
              child: Text('Investigation Case Details', overflow: TextOverflow.ellipsis),
            ),
            SizedBox(width: AppSpacing.sm),
            OfficerTag(),
          ],
        ),
      ),
      body: FutureBuilder<AuthorityCaseDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            final err = snapshot.error;
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ErrorState(
                title: 'Could not load case details',
                message: err is AuthorityApiException ? err.message : err.toString(),
                onRetry: _loadAll,
              ),
            );
          }

          final caseDetail = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_actionError != null) ...[
                  VeriqoPanel(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    backgroundColor: c.violationContainer,
                    borderColor: c.violation.withValues(alpha: 0.4),
                    child: Text(
                      _actionError!,
                      style: AppTypography.ui(fontSize: 13, color: c.onViolationContainer),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                _buildOverviewCard(caseDetail),
                const SizedBox(height: AppSpacing.md),
                _buildEvidenceCard(caseDetail),
                const SizedBox(height: AppSpacing.md),
                _buildActionsCard(caseDetail),
                const SizedBox(height: AppSpacing.md),
                _buildNotesCard(),
                const SizedBox(height: AppSpacing.md),
                _buildAuditTimelineCard(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOverviewCard(AuthorityCaseDetail item) {
    final c = context.appColors;
    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Case #${item.id.substring(0, 8)}',
                style: AppTypography.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.ink3,
                ),
              ),
              StatusChip(compact: true, label: item.status, kind: StatusKind.info),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.title,
            style: AppTypography.display(fontSize: 20, fontWeight: FontWeight.w600, color: c.ink),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.description,
            style: AppTypography.ui(fontSize: 14, color: c.ink2),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: c.hairline),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _infoRow('Department', item.department),
              _infoRow('State', item.stateCode ?? 'N/A'),
              _infoRow('District', item.districtCode ?? 'STATEWIDE'),
              _infoRow('Verified Jurisdiction', item.jurisdictionVerified ? 'YES' : 'NO'),
              _infoRow('Assigned Officer', item.assignedOfficerId ?? 'Unassigned'),
              if (item.savedProductId != null) _infoRow('Saved Product ID', item.savedProductId!),
              if (item.inspectionId != null) _infoRow('Inspection Ref', item.inspectionId!),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.ui(fontSize: 11.5, color: c.ink3)),
        const SizedBox(height: 2),
        Text(value, style: AppTypography.mono(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ink)),
      ],
    );
  }

  Widget _buildEvidenceCard(AuthorityCaseDetail item) {
    final c = context.appColors;
    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Consumer Evidence', style: AppTypography.ui(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: AppSpacing.sm),
          if (item.evidenceImages.isEmpty)
            Text('No evidence images attached to this complaint.', style: AppTypography.ui(fontSize: 13, color: c.ink3))
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: item.evidenceImages.map((img) {
                final url = (img is Map<String, dynamic> ? img['url'] : img.toString()) as String?;
                if (url == null || url.isEmpty) return const SizedBox.shrink();
                return ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  child: Image.network(
                    url,
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 88,
                      height: 88,
                      color: c.sunken,
                      child: Icon(Icons.broken_image_outlined, size: 22, color: c.ink3),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(AuthorityCaseDetail item) {
    final c = context.appColors;
    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Operational Actions', style: AppTypography.ui(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                onPressed: _isAssigning ? null : () => _handleSelfAssign(item),
                icon: const Icon(Icons.assignment_ind_outlined, size: 17),
                label: Text(item.assignedOfficerId == null ? 'Assign to Me' : 'Reassign to Me'),
              ),
              OutlinedButton.icon(
                onPressed: _isTransitioning ? null : () => _showTransitionDialog(item),
                icon: const Icon(Icons.published_with_changes_outlined, size: 17),
                label: const Text('Update Status'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard() {
    final c = context.appColors;
    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Confidential Investigation Notes',
                  style: AppTypography.ui(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink),
                ),
              ),
              Text(
                'INTERNAL ONLY',
                style: AppTypography.mono(fontSize: 11, fontWeight: FontWeight.w700, color: c.violation),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _noteController,
            maxLines: 3,
            style: AppTypography.ui(fontSize: 13.5, color: c.ink),
            decoration: const InputDecoration(
              hintText: 'Record internal findings or enforcement notes...',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _isSubmittingNote ? null : _handleAddNote,
              child: _isSubmittingNote
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Add Note'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<List<CaseNote>>(
            future: _notesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)));
              }
              final notes = snapshot.data ?? [];
              if (notes.isEmpty) {
                return Text('No internal notes recorded yet.', style: AppTypography.ui(fontSize: 13, color: c.ink3));
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: notes.length,
                separatorBuilder: (_, _) => Divider(height: AppSpacing.lg, color: c.hairline),
                itemBuilder: (context, idx) {
                  final n = notes[idx];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.noteText, style: AppTypography.ui(fontSize: 13.5, color: c.ink2)),
                      const SizedBox(height: 4),
                      Text(
                        'By ${n.authorId.substring(0, 8)} · ${n.createdAt.toLocal().toString().split('.').first}',
                        style: AppTypography.mono(fontSize: 11, color: c.ink3),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAuditTimelineCard() {
    final c = context.appColors;
    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Case Audit Timeline', style: AppTypography.ui(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<List<CaseAuditEvent>>(
            future: _auditFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)));
              }
              final events = snapshot.data ?? [];
              if (events.isEmpty) {
                return Text('No audit events available.', style: AppTypography.ui(fontSize: 13, color: c.ink3));
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: events.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, idx) {
                  final e = events[idx];
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: c.brand, shape: BoxShape.circle),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.action, style: AppTypography.ui(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
                            if (e.previousState != null || e.newState != null)
                              Text(
                                '${e.previousState ?? "NONE"} -> ${e.newState ?? "NONE"}',
                                style: AppTypography.mono(fontSize: 11, color: c.ink2),
                              ),
                            Text(
                              'By ${e.actorId.substring(0, 8)} · ${e.createdAt.toLocal().toString().split('.').first}',
                              style: AppTypography.mono(fontSize: 11, color: c.ink3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
