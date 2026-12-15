import 'dart:convert';
import 'dart:developer' as developer;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../theme/veriqo_theme.dart';
import '../../widgets/kpi_tile.dart';
import '../../widgets/officer_tag.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import 'inspection_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashboardData> _dashboardFuture;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<_DashboardData> _loadDashboard() async {
    debugPrint('DASHBOARD: loading inspections');
    try {
      final client = Supabase.instance.client;
      final results = await Future.wait<dynamic>([
        _count(client),
        _count(client, compliant: true),
        _count(client, compliant: false),
        _recent(client),
        _analytics(client),
      ]);
      final analytics = results[4] as _AnalyticsData;
      return _DashboardData(
        total: results[0] as int,
        compliant: results[1] as int,
        violations: results[2] as int,
        inspections: results[3] as List<Map<String, dynamic>>,
        trend: analytics.trend,
        topViolations: analytics.topViolations,
        isOfflineFallback: false,
      );
    } catch (error, stackTrace) {
      developer.log(
        'Supabase offline or unconfigured for authority dashboard. Using local dataset.',
        name: 'authority_dashboard',
        error: error,
        stackTrace: stackTrace,
      );
      return _buildDemoDashboardData();
    }
  }

  _DashboardData _buildDemoDashboardData() {
    final now = DateTime.now();
    return _DashboardData(
      total: 18,
      compliant: 14,
      violations: 4,
      isOfflineFallback: true,
      inspections: [
        {
          'product_name': 'Organic Mountain Forest Honey 500g',
          'mrp': '₹350',
          'net_quantity': '500 g',
          'manufacturer': 'Nature Organics India Ltd.',
          'is_compliant': true,
          'inspected_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
          'possible_issues': <dynamic>[],
        },
        {
          'product_name': 'Super Crispy Potato Chips 85g',
          'mrp': '₹30',
          'net_quantity': '85 g',
          'manufacturer': 'CrunchCo Foods',
          'is_compliant': false,
          'inspected_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
          'possible_issues': [
            {'issue': 'Missing customer care email / helpline'},
          ],
        },
        {
          'product_name': 'Almond Milk 1000ml (Sugar Free)',
          'mrp': '₹240',
          'net_quantity': '1000 ml',
          'manufacturer': 'PlantFresh Beverages Ltd.',
          'is_compliant': true,
          'inspected_at': now.subtract(const Duration(days: 1)).toIso8601String(),
          'possible_issues': <dynamic>[],
        },
        {
          'product_name': 'Instant Masala Noodles 280g (Pack of 4)',
          'mrp': '₹60',
          'net_quantity': '280 g',
          'manufacturer': 'QuickMeals Pvt Ltd.',
          'is_compliant': false,
          'inspected_at': now.subtract(const Duration(days: 2)).toIso8601String(),
          'possible_issues': [
            {'issue': 'MRP font size below statutory height specification'},
          ],
        },
      ],
      trend: [
        _TrendPoint(day: now.subtract(const Duration(days: 6)), rate: 65),
        _TrendPoint(day: now.subtract(const Duration(days: 5)), rate: 70),
        _TrendPoint(day: now.subtract(const Duration(days: 4)), rate: 68),
        _TrendPoint(day: now.subtract(const Duration(days: 3)), rate: 75),
        _TrendPoint(day: now.subtract(const Duration(days: 2)), rate: 72),
        _TrendPoint(day: now.subtract(const Duration(days: 1)), rate: 78),
        _TrendPoint(day: now, rate: 77),
      ],
      topViolations: const [
        _IssueCount(
          title: 'Rule 6(1)(h): Customer care contact info missing or incomplete',
          count: 3,
        ),
        _IssueCount(
          title: 'Rule 7: MRP & Net Qty minimum font height non-compliance',
          count: 2,
        ),
        _IssueCount(
          title: 'Rule 6(1)(d): Month & year of manufacture/packing omitted',
          count: 1,
        ),
      ],
    );
  }

  Future<int> _count(SupabaseClient client, {bool? compliant}) async {
    var query = client.from('inspections').select('product_name');
    if (compliant != null) query = query.eq('is_compliant', compliant);
    final response = await query.count(CountOption.exact);
    return response.count;
  }

  Future<List<Map<String, dynamic>>> _recent(SupabaseClient client) async {
    final response = await client
        .from('inspections')
        .select(
          'product_name, mrp, net_quantity, manufacturer, address, '
          'packing_date, customer_care, ai_report, image_url, inspected_at, '
          'is_compliant, missing_information, possible_issues',
        )
        .order('inspected_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<_AnalyticsData> _analytics(SupabaseClient client) async {
    final cutoff = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 30))
        .toIso8601String();
    final response = await client
        .from('inspections')
        .select('inspected_at, is_compliant, possible_issues')
        .gte('inspected_at', cutoff)
        .order('inspected_at', ascending: true);
    final records = List<Map<String, dynamic>>.from(response);

    final dailyTotals = <DateTime, int>{};
    final dailyCompliant = <DateTime, int>{};
    final issueCounts = <String, _IssueCount>{};
    for (final record in records) {
      final inspectedAt = DateTime.tryParse(
        record['inspected_at']?.toString() ?? '',
      );
      if (inspectedAt != null) {
        final day = DateTime.utc(
          inspectedAt.year,
          inspectedAt.month,
          inspectedAt.day,
        );
        dailyTotals[day] = (dailyTotals[day] ?? 0) + 1;
        if (record['is_compliant'] == true) {
          dailyCompliant[day] = (dailyCompliant[day] ?? 0) + 1;
        }
      }
      for (final title in _issueTitles(record['possible_issues'])) {
        final key = title.toLowerCase();
        final current = issueCounts[key];
        issueCounts[key] = _IssueCount(
          title: current?.title ?? title,
          count: (current?.count ?? 0) + 1,
        );
      }
    }

    final trend = dailyTotals.entries
        .map(
          (entry) => _TrendPoint(
            day: entry.key,
            rate: ((dailyCompliant[entry.key] ?? 0) / entry.value * 100).round(),
          ),
        )
        .toList();
    final topViolations = issueCounts.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    return _AnalyticsData(
      trend: trend,
      topViolations: topViolations.take(4).toList(),
    );
  }

  Future<void> _refresh() async {
    setState(() => _dashboardFuture = _loadDashboard());
    await _dashboardFuture;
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
                'Authority Console',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            OfficerTag(),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh console',
            icon: Icon(Icons.refresh_outlined, color: c.ink2),
          ),
        ],
      ),
      body: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              snapshot.data == null) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: const [
                SkeletonList(itemCount: 2),
                SizedBox(height: AppSpacing.md),
                SkeletonList(itemCount: 4),
              ],
            );
          }
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ErrorState(
                title: 'Unable to load Authority Console',
                message: snapshot.error.toString(),
                onRetry: _refresh,
              ),
            );
          }
          return _DashboardView(
            data: snapshot.data!,
            searchController: _searchController,
            onRefresh: _refresh,
          );
        },
      ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.total,
    required this.compliant,
    required this.violations,
    required this.inspections,
    required this.trend,
    required this.topViolations,
    this.isOfflineFallback = false,
  });

  final int total;
  final int compliant;
  final int violations;
  final List<Map<String, dynamic>> inspections;
  final List<_TrendPoint> trend;
  final List<_IssueCount> topViolations;
  final bool isOfflineFallback;

  int get rate => total == 0 ? 0 : (compliant / total * 100).round();
}

class _AnalyticsData {
  const _AnalyticsData({required this.trend, required this.topViolations});
  final List<_TrendPoint> trend;
  final List<_IssueCount> topViolations;
}

class _TrendPoint {
  const _TrendPoint({required this.day, required this.rate});
  final DateTime day;
  final int rate;
}

class _IssueCount {
  const _IssueCount({required this.title, required this.count});
  final String title;
  final int count;
}

class _DashboardView extends StatelessWidget {
  const _DashboardView({
    required this.data,
    required this.searchController,
    required this.onRefresh,
  });

  final _DashboardData data;
  final TextEditingController searchController;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final query = searchController.text.trim().toLowerCase();
    final filteredInspections = query.isEmpty
        ? data.inspections
        : data.inspections.where((item) {
            final name = (item['product_name']?.toString() ?? '').toLowerCase();
            final maker = (item['manufacturer']?.toString() ?? '').toLowerCase();
            return name.contains(query) || maker.contains(query);
          }).toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: RefreshIndicator(
            color: c.brand,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                const AuthorityTabStrip(active: AuthoritySection.overview),
                const SizedBox(height: AppSpacing.md),

                if (data.isOfflineFallback) ...[
                  const OfflineBanner(
                    message: 'Offline mode: showing local enforcement dataset.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // HERO KPI (OVERALL COMPLIANCE) + 2-COLUMN KPI GRID
                KpiTile(
                  isHero: true,
                  label: 'Overall Compliance Rate',
                  value: '${data.rate}%',
                  caption: '${data.compliant} of ${data.total} audited products',
                  delta: data.trend.length >= 2
                      ? '${data.trend.last.rate - data.trend.first.rate >= 0 ? '+' : ''}${data.trend.last.rate - data.trend.first.rate}% 30d'
                      : '30d',
                  valueColor: c.brand,
                  deltaColor: c.brand,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: KpiTile(
                        label: 'Products Scanned',
                        value: _format(data.total),
                        caption: 'records',
                        onTap: () => Navigator.of(context).pushNamed('/products'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: KpiTile(
                        label: 'Violations Flagged',
                        value: _format(data.violations),
                        caption: 'non-compliant',
                        valueColor: data.violations > 0 ? c.violation : c.ink,
                        onTap: () => Navigator.of(context).pushNamed('/inspections'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),

                // TREND CHART (fl_chart) + COMPLIANCE RISK DONUT
                LayoutBuilder(
                  builder: (context, constraints) {
                    final trendCard = _TrendCard(trend: data.trend);
                    final riskCard = _RiskDonutCard(data: data);
                    if (constraints.maxWidth < 720) {
                      return Column(
                        children: [
                          trendCard,
                          const SizedBox(height: AppSpacing.md),
                          riskCard,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: trendCard),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(flex: 2, child: riskCard),
                      ],
                    );
                  },
                ),

                const SizedBox(height: AppSpacing.lg),

                // TOP VIOLATIONS (HORIZONTAL BARS)
                _TopViolationsCard(topViolations: data.topViolations),

                const SizedBox(height: AppSpacing.lg),

                // RECENT SCANS TABLE-AS-LIST
                SectionHeader(
                  title: 'Recent Inspections',
                  actionLabel: 'View all',
                  onAction: () => Navigator.of(context).pushNamed('/inspections'),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: searchController,
                  style: AppTypography.ui(fontSize: 14, color: c.ink),
                  decoration: InputDecoration(
                    hintText: 'Filter recent scans by product or manufacturer...',
                    prefixIcon: Icon(Icons.search_outlined, size: 19, color: c.ink3),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, size: 18, color: c.ink3),
                            onPressed: searchController.clear,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                if (filteredInspections.isEmpty)
                  EmptyState(
                    icon: Icons.assignment_outlined,
                    title: query.isNotEmpty ? 'No matching scans' : 'No inspections yet',
                    message: query.isNotEmpty
                        ? 'Try another product or manufacturer name.'
                        : 'Scanned products will appear here.',
                  )
                else
                  VeriqoPanel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (int i = 0; i < filteredInspections.take(8).length; i++) ...[
                          if (i > 0) Divider(height: 1, color: c.hairline),
                          _DenseInspectionRow(item: filteredInspections[i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _format(int value) => value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ',',
      );
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend});
  final List<_TrendPoint> trend;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final avg = trend.isEmpty
        ? 0
        : (trend.map((p) => p.rate).reduce((a, b) => a + b) / trend.length).round();

    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Compliance Trend',
                  style: AppTypography.ui(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              if (trend.length >= 2)
                Text(
                  '$avg% avg',
                  style: AppTypography.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.brand,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Last 30 days',
            style: AppTypography.ui(fontSize: 12.5, color: c.ink3),
          ),
          const SizedBox(height: AppSpacing.md),
          if (trend.isEmpty)
            Container(
              height: 140,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.sunken,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Text(
                'No inspection data recorded in the last 30 days.',
                textAlign: TextAlign.center,
                style: AppTypography.ui(fontSize: 13, color: c.ink2),
              ),
            )
          else if (trend.length < 2)
            Container(
              height: 140,
              padding: const EdgeInsets.all(AppSpacing.lg),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.sunken,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.show_chart_rounded, size: 24, color: c.ink3),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Not enough days yet to plot a trend',
                    style: AppTypography.ui(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${trend.first.rate}% recorded on ${trend.first.day.day}/${trend.first.day.month}. At least 2 active days are required.',
                    textAlign: TextAlign.center,
                    style: AppTypography.ui(fontSize: 12, color: c.ink2),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 100,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: c.hairline,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        reservedSize: 34,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}%',
                          style: AppTypography.mono(fontSize: 10, color: c.ink3),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: (trend.length / 3).ceilToDouble().clamp(1, 10),
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= trend.length) return const SizedBox.shrink();
                          final d = trend[idx].day;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${d.day}/${d.month}',
                              style: AppTypography.mono(fontSize: 10, color: c.ink3),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (int i = 0; i < trend.length; i++)
                          FlSpot(i.toDouble(), trend[i].rate.toDouble()),
                      ],
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: c.brand,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 3,
                          color: c.brand,
                          strokeWidth: 1.5,
                          strokeColor: c.surface,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: c.brand.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RiskDonutCard extends StatelessWidget {
  const _RiskDonutCard({required this.data});
  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final nonCompliantPct =
        data.total == 0 ? 0 : (data.violations / data.total * 100).round();

    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Compliance Risk',
            style: AppTypography.ui(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 36,
                        startDegreeOffset: -90,
                        sections: data.total == 0
                            ? [
                                PieChartSectionData(
                                  value: 1,
                                  color: c.sunken,
                                  radius: 12,
                                  showTitle: false,
                                ),
                              ]
                            : [
                                PieChartSectionData(
                                  value: data.compliant.toDouble(),
                                  color: c.compliant,
                                  radius: 12,
                                  showTitle: false,
                                ),
                                PieChartSectionData(
                                  value: data.violations.toDouble(),
                                  color: c.violation,
                                  radius: 12,
                                  showTitle: false,
                                ),
                              ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${data.rate}%',
                          style: AppTypography.display(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          'PASS',
                          style: AppTypography.mono(fontSize: 9.5, color: c.ink3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GlyphLegendItem(
                      kind: StatusKind.compliant,
                      color: c.compliant,
                      label: 'Compliant',
                      detail: '${data.rate}% (${data.compliant})',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _GlyphLegendItem(
                      kind: StatusKind.violation,
                      color: c.violation,
                      label: 'Violation',
                      detail: '$nonCompliantPct% (${data.violations})',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlyphLegendItem extends StatelessWidget {
  const _GlyphLegendItem({
    required this.kind,
    required this.color,
    required this.label,
    required this.detail,
  });

  final StatusKind kind;
  final Color color;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      children: [
        StatusGlyph(kind: kind, color: color, innerColor: c.surface, size: 16),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.ui(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              Text(
                detail,
                style: AppTypography.mono(fontSize: 12, color: c.ink2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopViolationsCard extends StatelessWidget {
  const _TopViolationsCard({required this.topViolations});
  final List<_IssueCount> topViolations;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final maxCount = topViolations.isEmpty
        ? 1
        : topViolations.map((e) => e.count).reduce((a, b) => a > b ? a : b);

    return VeriqoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Top Violations',
                  style: AppTypography.ui(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              Text(
                'FREQUENCY',
                style: AppTypography.mono(fontSize: 10.5, color: c.ink3),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (topViolations.isEmpty)
            Text(
              'No recurring violation categories recorded yet.',
              style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
            )
          else
            for (int i = 0; i < topViolations.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              Builder(
                builder: (context) {
                  final item = topViolations[i];
                  final ratio = maxCount == 0 ? 0.0 : (item.count / maxCount).clamp(0.08, 1.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(fontSize: 13, color: c.ink),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${item.count}',
                            style: AppTypography.mono(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.violation,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: c.sunken,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            i == 0 ? c.violation : c.needsReview,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _DenseInspectionRow extends StatelessWidget {
  const _DenseInspectionRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isCompliant = item['is_compliant'] == true;
    final name = (item['product_name']?.toString().trim() ?? '');
    final maker = (item['manufacturer']?.toString().trim() ?? '');
    final mrp = (item['mrp']?.toString().trim() ?? '');
    final issues = _issueCount(item['possible_issues']);

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InspectionDetailsScreen(inspection: item),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              StatusGlyph(
                kind: isCompliant ? StatusKind.compliant : StatusKind.violation,
                color: isCompliant ? c.compliant : c.violation,
                innerColor: c.surface,
                size: 16,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isNotEmpty ? name : 'Unnamed product',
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
                        if (maker.isNotEmpty) maker,
                        if (mrp.isNotEmpty) 'MRP $mrp',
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
                label: isCompliant ? 'Compliant' : 'Violation',
                kind: isCompliant ? StatusKind.compliant : StatusKind.violation,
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

List<String> _issueTitles(Object? value) {
  if (value == null) return const [];
  final text = value.toString().trim();
  if (text.isEmpty) return const [];

  Object decoded = text;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return text
        .split(RegExp(r'[\n;]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  if (decoded is List) {
    return decoded
        .map(_issueTitle)
        .whereType<String>()
        .where((title) => title.isNotEmpty)
        .toList();
  }
  final title = _issueTitle(decoded);
  return title == null || title.isEmpty ? const [] : [title];
}

String? _issueTitle(Object? value) {
  if (value is String) return value.trim();
  if (value is Map) {
    for (final key in ['title', 'issue', 'name', 'description', 'message']) {
      final candidate = value[key]?.toString().trim();
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }
  }
  return value?.toString().trim();
}
