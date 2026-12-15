import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../theme/veriqo_theme.dart';
import '../../widgets/officer_tag.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import 'inspection_details_screen.dart';

class InspectionsScreen extends StatefulWidget {
  const InspectionsScreen({super.key});

  @override
  State<InspectionsScreen> createState() => _InspectionsScreenState();
}

class _InspectionsScreenState extends State<InspectionsScreen> {
  static const _pageSize = 10;
  late Future<_InspectionData> _inspectionsFuture;
  final _searchController = TextEditingController();
  String _statusFilter = 'All';
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _inspectionsFuture = _loadInspections();
    _searchController.addListener(_resetPage);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_resetPage)
      ..dispose();
    super.dispose();
  }

  Future<_InspectionData> _loadInspections() async {
    final client = Supabase.instance.client;
    final results = await Future.wait<dynamic>([
      client.from('inspections').select('product_name').count(CountOption.exact),
      client
          .from('inspections')
          .select(
            'product_name, mrp, net_quantity, manufacturer, address, '
            'packing_date, customer_care, ai_report, image_url, inspected_at, '
            'is_compliant, missing_information, possible_issues',
          )
          .order('inspected_at', ascending: false)
          .limit(200),
    ]);
    return _InspectionData(
      total: (results[0] as PostgrestResponse).count,
      rows: List<Map<String, dynamic>>.from(results[1]),
    );
  }

  void _resetPage() {
    if (mounted && _page != 0) setState(() => _page = 0);
  }

  Future<void> _refresh() async {
    setState(() => _inspectionsFuture = _loadInspections());
    await _inspectionsFuture;
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> inspections) {
    final search = _searchController.text.trim().toLowerCase();
    return inspections.where((inspection) {
      final matchesStatus = _statusFilter == 'All' ||
          (_statusFilter == 'Compliant'
              ? inspection['is_compliant'] == true
              : inspection['is_compliant'] == false);
      final product =
          inspection['product_name']?.toString().toLowerCase() ?? '';
      final manufacturer =
          inspection['manufacturer']?.toString().toLowerCase() ?? '';
      return matchesStatus &&
          (search.isEmpty ||
              product.contains(search) ||
              manufacturer.contains(search));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Flexible(child: Text('Inspections', overflow: TextOverflow.ellipsis)),
            SizedBox(width: AppSpacing.sm),
            OfficerTag(),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh inspections',
            icon: Icon(Icons.refresh_outlined, color: c.ink2),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<_InspectionData>(
          future: _inspectionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: const [SkeletonList(itemCount: 5)],
              );
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ErrorState(
                  title: 'Unable to load inspections',
                  message: snapshot.error.toString(),
                  onRetry: _refresh,
                ),
              );
            }
            final inspections = _filtered(snapshot.data?.rows ?? const []);
            return _PageContent(
              inspections: inspections,
              total: snapshot.data?.total ?? 0,
              page: _page,
              pageSize: _pageSize,
              searchController: _searchController,
              statusFilter: _statusFilter,
              onFilterChanged: (value) => setState(() {
                _statusFilter = value;
                _page = 0;
              }),
              onPageChanged: (page) => setState(() => _page = page),
              onRefresh: _refresh,
            );
          },
        ),
      ),
    );
  }
}

class _InspectionData {
  const _InspectionData({required this.total, required this.rows});

  final int total;
  final List<Map<String, dynamic>> rows;
}

class _PageContent extends StatelessWidget {
  const _PageContent({
    required this.inspections,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.searchController,
    required this.statusFilter,
    required this.onFilterChanged,
    required this.onPageChanged,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> inspections;
  final int total;
  final int page;
  final int pageSize;
  final TextEditingController searchController;
  final String statusFilter;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<int> onPageChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final pageCount = inspections.isEmpty
        ? 1
        : (inspections.length / pageSize).ceil();
    final safePage = page >= pageCount ? pageCount - 1 : page;
    final start = safePage * pageSize;
    final rows = inspections.skip(start).take(pageSize).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: RefreshIndicator(
          color: c.brand,
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              const AuthorityTabStrip(active: AuthoritySection.inspections),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: searchController,
                style: AppTypography.ui(fontSize: 14, color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Search product or manufacturer...',
                  prefixIcon: Icon(Icons.search_outlined, size: 19, color: c.ink3),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in const ['All', 'Compliant', 'Violation'])
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: statusFilter == f,
                          showCheckmark: false,
                          onSelected: (_) => onFilterChanged(f),
                        ),
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Showing ${inspections.length} of $total',
                      style: AppTypography.mono(fontSize: 12, color: c.ink3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (rows.isEmpty)
                const EmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'No inspections found',
                  message: 'Adjust your search or status filter.',
                )
              else
                VeriqoPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (int i = 0; i < rows.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: c.hairline),
                        _InspectionListRow(inspection: rows[i]),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: safePage > 0 ? () => onPageChanged(safePage - 1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    '${safePage + 1} / $pageCount',
                    style: AppTypography.mono(fontSize: 12.5, color: c.ink2),
                  ),
                  IconButton(
                    onPressed: safePage + 1 < pageCount
                        ? () => onPageChanged(safePage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InspectionListRow extends StatelessWidget {
  const _InspectionListRow({required this.inspection});
  final Map<String, dynamic> inspection;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final compliant = inspection['is_compliant'] == true;
    final mrp = (inspection['mrp']?.toString() ?? '').trim();
    final qty = (inspection['net_quantity']?.toString() ?? '').trim();
    final issues = _issueCount(inspection['possible_issues']);

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InspectionDetailsScreen(inspection: inspection),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              StatusGlyph(
                kind: compliant ? StatusKind.compliant : StatusKind.violation,
                color: compliant ? c.compliant : c.violation,
                innerColor: c.surface,
                size: 16,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inspection['product_name']?.toString() ?? 'Unnamed product',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (mrp.isNotEmpty) 'MRP $mrp',
                        if (qty.isNotEmpty) qty,
                        '$issues ${issues == 1 ? 'issue' : 'issues'}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(fontSize: 11.5, color: c.ink3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusChip(
                compact: true,
                label: compliant ? 'Compliant' : 'Violation',
                kind: compliant ? StatusKind.compliant : StatusKind.violation,
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.ink3),
            ],
          ),
        ),
      ),
    );
  }
}

int _issueCount(Object? value) {
  if (value == null) return 0;
  final text = value.toString().trim();
  if (text.isEmpty) return 0;
  try {
    final decoded = jsonDecode(text);
    if (decoded is List) return decoded.length;
    if (decoded is Map) return 1;
  } on FormatException {
    // plain text
  }
  return 1;
}
