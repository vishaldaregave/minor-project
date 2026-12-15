import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/dashboard/authority_cases_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/dashboard/inspection_details_screen.dart';
import 'screens/dashboard/inspections_screen.dart';
import 'screens/dashboard/products_screen.dart';
import 'screens/dashboard/report_violation_dialog.dart';
import 'screens/food_safety/food_safety_screen.dart';
import 'services/compliance_analysis.dart';
import 'services/consumer_issue_api_service.dart';
import 'services/gemini_ai_analysis_service.dart';
import 'services/legal_rules_retrieval_service.dart';
import 'services/supabase_service.dart';
import 'theme/veriqo_theme.dart';
import 'widgets/declaration_row.dart';
import 'widgets/pulse_ring.dart';
import 'widgets/scan_frame.dart';
import 'widgets/section_header.dart';
import 'widgets/state_views.dart';
import 'widgets/status_chip.dart';
import 'widgets/verdict_header.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseKey = String.fromEnvironment('SUPABASE_KEY');

  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
      SupabaseService.isReady = true;
      debugPrint('Supabase initialized with custom credentials.');
    } catch (e) {
      debugPrint('Supabase initialization error: $e');
    }
  } else {
    debugPrint('Supabase credentials not provided; running in local offline mode.');
  }

  runApp(const LegalCheckApp());
}

class LegalCheckApp extends StatelessWidget {
  const LegalCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'VERIQO',
      initialRoute: kIsWeb ? '/dashboard' : '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/scan': (_) => const ScanScreen(),
        '/dashboard': (_) => const DashboardScreen(),
        '/authority/cases': (_) => const AuthorityCasesScreen(),
        '/inspections': (_) => const InspectionsScreen(),
        '/products': (_) => const ProductsScreen(),
        '/food-safety': (_) => const FoodSafetyScreen(),
      },
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
    );
  }
}

// ======================================================
// NAVIGATION SHELL & HOME SCREEN
// ======================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Bottom bar order: 0 Home, 1 History, 2 Scan (raised centre), 3 Safety, 4 Authority
  int selectedIndex = 0;
  late Future<_HomeSummaryData> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = _loadHomeSummary();
  }

  Future<_HomeSummaryData> _loadHomeSummary() async {
    final service = SupabaseService();
    final countsFuture = service.fetchSummaryCounts();
    final recentFuture = service.fetchInspections(limit: 40);
    final counts = await countsFuture;
    final recent = await recentFuture;
    return _HomeSummaryData(counts: counts, recent: recent);
  }

  void _refreshHome() {
    if (!mounted) return;
    setState(() {
      _homeFuture = _loadHomeSummary();
    });
  }

  Future<void> _openScanScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    _refreshHome();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Scaffold(
      appBar: selectedIndex == 0
          ? AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: AppSpacing.lg,
              title: const VeriqoBrandMark(),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: StatusChip(
                    compact: true,
                    label: SupabaseService.isReady ? 'Synced' : 'Offline',
                    kind: SupabaseService.isReady ? StatusKind.info : StatusKind.needsReview,
                    semanticsLabel: SupabaseService.isReady
                        ? 'Cloud sync active'
                        : 'Offline local mode',
                  ),
                ),
                IconButton(
                  onPressed: _refreshHome,
                  tooltip: 'Refresh',
                  icon: Icon(Icons.refresh_outlined, color: c.ink2, size: 22),
                ),
              ],
            )
          : null,
      body: _buildSelectedPage(),
      bottomNavigationBar: _VeriqoBottomBar(
        selectedIndex: selectedIndex,
        onSelect: (index) {
          setState(() {
            selectedIndex = index;
            if (index == 0) {
              _homeFuture = _loadHomeSummary();
            }
          });
        },
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      case 1:
        return const RecordsScreen(title: 'Inspection History');
      case 2:
        return const ScanScreen();
      case 3:
        return const FoodSafetyScreen();
      case 4:
        return const DashboardScreen();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
    final c = context.appColors;

    return SafeArea(
      child: RefreshIndicator(
        color: c.brand,
        onRefresh: () async {
          final next = _loadHomeSummary();
          setState(() => _homeFuture = next);
          await next;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            if (!SupabaseService.isReady) ...[
              const OfflineBanner(),
              const SizedBox(height: AppSpacing.md),
            ],

            FutureBuilder<_HomeSummaryData>(
              future: _homeFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    snapshot.data == null) {
                  return const Column(
                    children: [
                      SkeletonList(itemCount: 2),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonList(itemCount: 4),
                    ],
                  );
                }

                if (snapshot.hasError && snapshot.data == null) {
                  return ErrorState(
                    title: 'Could not load audits',
                    message: snapshot.error.toString(),
                    onRetry: _refreshHome,
                  );
                }

                final counts = snapshot.data?.counts ??
                    const InspectionSummaryCounts(total: 0, violations: 0);
                final passed = (counts.total - counts.violations).clamp(0, counts.total);
                final passRate = counts.total == 0 ? 0.0 : passed / counts.total;
                final passPct = (passRate * 100).round();
                final allRecent = snapshot.data?.recent ?? const <Map<String, dynamic>>[];

                final now = DateTime.now();
                final todayScans = <Map<String, dynamic>>[];
                final earlierScans = <Map<String, dynamic>>[];

                for (final item in allRecent.take(8)) {
                  final dt = DateTime.tryParse(item['inspected_at']?.toString() ?? '')?.toLocal();
                  if (dt != null &&
                      dt.year == now.year &&
                      dt.month == now.month &&
                      dt.day == now.day) {
                    todayScans.add(item);
                  } else {
                    earlierScans.add(item);
                  }
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // COMPLIANCE PULSE SUMMARY
                    VeriqoPanel(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              PulseRing(
                                percentage: passRate,
                                centerLabel: counts.total == 0 ? '—' : '$passPct%',
                                centerSublabel: 'PASS RATE',
                                size: 96,
                                strokeWidth: 8,
                              ),
                              const SizedBox(width: AppSpacing.lg),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Compliance Pulse',
                                      style: AppTypography.display(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w600,
                                        color: c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      counts.total == 0
                                          ? 'Scan a product label to begin auditing.'
                                          : '$passed of ${counts.total} audited labels passed Legal Metrology checks.',
                                      style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Wrap(
                                      spacing: AppSpacing.md,
                                      runSpacing: AppSpacing.xs,
                                      children: [
                                        _PulseStat(
                                          label: 'Total audits',
                                          value: '${counts.total}',
                                          color: c.ink,
                                        ),
                                        _PulseStat(
                                          label: 'Flagged',
                                          value: '${counts.violations}',
                                          color: counts.violations > 0 ? c.violation : c.ink2,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Divider(height: 1, color: c.hairline),
                          const SizedBox(height: AppSpacing.lg),
                          // TWO PRIMARY ACTIONS: Scan Label (filled) + Food Safety (tonal)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final stack = MediaQuery.textScalerOf(context).scale(14) >= 17 ||
                                  constraints.maxWidth < 310;
                              final scanBtn = FilledButton.icon(
                                onPressed: _openScanScreen,
                                icon: const Icon(Icons.qr_code_scanner_outlined, size: 19),
                                label: const Text('Scan Label'),
                              );
                              final safetyBtn = FilledButton.tonalIcon(
                                onPressed: () => setState(() => selectedIndex = 3),
                                style: FilledButton.styleFrom(
                                  backgroundColor: c.brandContainer,
                                  foregroundColor: c.onBrandContainer,
                                  minimumSize: const Size(48, 48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.button),
                                  ),
                                ),
                                icon: const Icon(Icons.biotech_outlined, size: 19),
                                label: const Text('Food Safety'),
                              );

                              if (stack) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    scanBtn,
                                    const SizedBox(height: AppSpacing.sm),
                                    safetyBtn,
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: scanBtn),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(child: safetyBtn),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    SectionHeader(
                      title: 'Recent Scans',
                      actionLabel: 'View all',
                      onAction: () => setState(() => selectedIndex = 1),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    if (allRecent.isEmpty)
                      EmptyState(
                        icon: Icons.assignment_outlined,
                        title: 'No inspections yet',
                        message: 'Scan a packaged product label to check MRP, net quantity, and mandatory declarations.',
                        actionLabel: 'Scan First Label',
                        onAction: _openScanScreen,
                      )
                    else ...[
                      if (todayScans.isNotEmpty) ...[
                        _DateGroupLabel(label: 'Today'),
                        const SizedBox(height: AppSpacing.xs),
                        _GroupedScanList(items: todayScans),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (earlierScans.isNotEmpty) ...[
                        _DateGroupLabel(label: 'Earlier'),
                        const SizedBox(height: AppSpacing.xs),
                        _GroupedScanList(items: earlierScans),
                      ],
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseStat extends StatelessWidget {
  const _PulseStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTypography.mono(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.ui(fontSize: 12.5, color: c.ink3),
        ),
      ],
    );
  }
}

class _DateGroupLabel extends StatelessWidget {
  const _DateGroupLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.mono(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: c.ink3,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _GroupedScanList extends StatelessWidget {
  const _GroupedScanList({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return VeriqoPanel(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card - 1),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.hairline),
              _InspectionHistoryTile(inspection: items[i]),
            ],
          ],
        ),
      ),
    );
  }
}

/// Custom 5-item bottom bar:
/// Home, History, raised centre Scan button (brand fill + brass ring), Safety, Authority.
/// Selected tab uses a short brand indicator and filled icon, not a grey pill.
class _VeriqoBottomBar extends StatelessWidget {
  const _VeriqoBottomBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.hairline)),
      ),
      padding: EdgeInsets.only(bottom: bottomPad, top: 4),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            _NavTabItem(
              label: 'Home',
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
            _NavTabItem(
              label: 'History',
              icon: Icons.history_outlined,
              selectedIcon: Icons.history_rounded,
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
            // Raised centre Scan button
            Expanded(
              child: Semantics(
                button: true,
                label: 'Scan Product Label',
                selected: selectedIndex == 2,
                child: InkResponse(
                  onTap: () => onSelect(2),
                  radius: 30,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Transform.translate(
                        offset: const Offset(0, -6),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: c.brand,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.brassFill, width: 2.2),
                          ),
                          child: Icon(
                            Icons.qr_code_scanner_rounded,
                            color: c.onBrand,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _NavTabItem(
              label: 'Safety',
              icon: Icons.biotech_outlined,
              selectedIcon: Icons.biotech_rounded,
              selected: selectedIndex == 3,
              onTap: () => onSelect(3),
            ),
            _NavTabItem(
              label: 'Authority',
              icon: Icons.shield_outlined,
              selectedIcon: Icons.shield_rounded,
              selected: selectedIndex == 4,
              onTap: () => onSelect(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppMotion.effective(context, AppMotion.fast),
                curve: AppMotion.curve,
                width: selected ? 20 : 0,
                height: 3,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: selected ? c.brand : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              Icon(
                selected ? selectedIcon : icon,
                size: 22,
                color: selected ? c.brand : c.ink3,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? c.brand : c.ink3,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeSummaryData {
  const _HomeSummaryData({required this.counts, required this.recent});

  final InspectionSummaryCounts counts;
  final List<Map<String, dynamic>> recent;
}

String _relativeTimeLabel(DateTime? timestamp) {
  if (timestamp == null) return '';
  final diff = DateTime.now().difference(timestamp);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}';
}

class _InspectionHistoryTile extends StatelessWidget {
  const _InspectionHistoryTile({
    required this.inspection,
    this.duplicateCount = 1,
    this.showThumbnail = false,
  });

  final Map<String, dynamic> inspection;
  final int duplicateCount;
  final bool showThumbnail;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final name = (inspection['product_name']?.toString() ?? '').trim();
    final manufacturer = (inspection['manufacturer']?.toString() ?? '').trim();
    final mrp = (inspection['mrp']?.toString() ?? '').trim();
    final netQty = (inspection['net_quantity']?.toString() ?? '').trim();
    final isCompliant = inspection['is_compliant'] == true;
    final imageUrl = (inspection['image_url']?.toString() ?? '').trim();
    final inspectedAt = DateTime.tryParse(
      inspection['inspected_at']?.toString() ?? '',
    )?.toLocal();

    final monoParts = <String>[
      if (mrp.isNotEmpty) 'MRP $mrp',
      if (netQty.isNotEmpty) netQty,
    ];
    final timeLabel = _relativeTimeLabel(inspectedAt);

    final statusKind = isCompliant ? StatusKind.compliant : StatusKind.violation;
    final statusColor = isCompliant ? c.compliant : c.violation;
    final statusWord = isCompliant ? 'Compliant' : 'Violation';

    return Semantics(
      button: true,
      label: '${name.isNotEmpty ? name : 'Unnamed Product'}, $statusWord',
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => InspectionDetailsScreen(inspection: inspection),
            ),
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                if (showThumbnail) ...[
                  _LabelThumbnail(imageUrl: imageUrl),
                  const SizedBox(width: AppSpacing.md),
                ] else ...[
                  StatusGlyph(
                    kind: statusKind,
                    color: statusColor,
                    innerColor: c.surface,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (showThumbnail) ...[
                            StatusGlyph(
                              kind: statusKind,
                              color: statusColor,
                              innerColor: c.surface,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              name.isNotEmpty ? name : 'Unnamed Product',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.ui(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                          if (duplicateCount > 1) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.sunken,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: c.hairline),
                              ),
                              child: Text(
                                '×$duplicateCount',
                                style: AppTypography.mono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: c.ink2,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (manufacturer.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          manufacturer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(fontSize: 13, color: c.ink2),
                        ),
                      ],
                      if (monoParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          monoParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(fontSize: 12, color: c.ink3),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      statusWord,
                      style: AppTypography.ui(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        timeLabel,
                        style: AppTypography.mono(fontSize: 11.5, color: c.ink3),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.ink3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LabelThumbnail extends StatelessWidget {
  const _LabelThumbnail({required this.imageUrl});
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final uri = Uri.tryParse(imageUrl);
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: c.sunken,
        borderRadius: BorderRadius.circular(AppRadius.input - 2),
        border: Border.all(color: c.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: valid
          ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.inventory_2_outlined,
                size: 20,
                color: c.ink3,
              ),
            )
          : Icon(Icons.inventory_2_outlined, size: 20, color: c.ink3),
    );
  }
}

// ======================================================
// HISTORY SCREEN
// ======================================================

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({
    super.key,
    required this.title,
    this.showViolations = false,
  });

  final String title;
  final bool showViolations;

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late Future<List<Map<String, dynamic>>> _recordsFuture;
  final TextEditingController _searchController = TextEditingController();
  late String _activeFilter;
  final Set<String> _dismissedKeys = {};

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.showViolations ? 'Violation' : 'All';
    _recordsFuture = _loadRecords();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadRecords() {
    return SupabaseService().fetchInspections(
      violationsOnly: widget.showViolations,
      limit: 200,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _dismissedKeys.clear();
      _recordsFuture = _loadRecords();
    });
    await _recordsFuture;
  }

  String _recordKey(Map<String, dynamic> r) {
    final name = (r['product_name']?.toString() ?? '').trim().toLowerCase();
    final maker = (r['manufacturer']?.toString() ?? '').trim().toLowerCase();
    return '$name|$maker';
  }

  void _shareInspection(Map<String, dynamic> item) {
    final name = item['product_name']?.toString() ?? 'Product';
    final status = item['is_compliant'] == true ? 'Compliant' : 'Violation';
    final mrp = item['mrp']?.toString() ?? 'N/A';
    final qty = item['net_quantity']?.toString() ?? 'N/A';
    final summary = 'VERIQO Audit: $name | Status: $status | MRP: $mrp | Net Qty: $qty';
    Clipboard.setData(ClipboardData(text: summary));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Inspection summary copied to clipboard.')),
    );
  }

  void _deleteRecord(String groupKey) {
    setState(() => _dismissedKeys.add(groupKey));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Removed from history view.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (mounted) {
              setState(() => _dismissedKeys.remove(groupKey));
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh history',
            icon: Icon(Icons.refresh_outlined, color: c.ink2),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!SupabaseService.isReady)
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
              child: OfflineBanner(),
            ),
          // Sticky search + filter chips
          Container(
            color: c.canvas,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  style: AppTypography.ui(fontSize: 14, color: c.ink),
                  decoration: InputDecoration(
                    hintText: 'Search product or manufacturer...',
                    prefixIcon: Icon(Icons.search_outlined, size: 20, color: c.ink3),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, size: 18, color: c.ink3),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in const ['All', 'Compliant', 'Violation', 'Food'])
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ChoiceChip(
                            label: Text(filter),
                            selected: _activeFilter == filter,
                            onSelected: (_) => setState(() => _activeFilter = filter),
                            showCheckmark: false,
                            selectedColor: c.brandContainer,
                            labelStyle: AppTypography.ui(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _activeFilter == filter ? c.onBrandContainer : c.ink2,
                            ),
                            side: BorderSide(
                              color: _activeFilter == filter ? c.brand : c.hairline,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.hairline),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _recordsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    snapshot.data == null) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: const [SkeletonList(itemCount: 5)],
                  );
                }
                if (snapshot.hasError) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      ErrorState(
                        title: 'Could not load inspection history',
                        message: snapshot.error.toString(),
                        onRetry: _refresh,
                      ),
                    ],
                  );
                }

                if (_activeFilter == 'Food') {
                  return RefreshIndicator(
                    color: c.brand,
                    onRefresh: _refresh,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        EmptyState(
                          icon: Icons.biotech_outlined,
                          title: 'Food Safety audits are analyzed live',
                          message: 'Open the Food Safety tab to scan ingredient lists against 3,175+ EFSA substances.',
                          actionLabel: 'Open Food Safety',
                          onAction: () => Navigator.of(context).pushNamed('/food-safety'),
                        ),
                      ],
                    ),
                  );
                }

                final allRecords = snapshot.data ?? const <Map<String, dynamic>>[];
                final query = _searchController.text.trim().toLowerCase();

                final filtered = allRecords.where((item) {
                  final key = _recordKey(item);
                  if (_dismissedKeys.contains(key)) return false;

                  if (_activeFilter == 'Compliant' && item['is_compliant'] != true) {
                    return false;
                  }
                  if (_activeFilter == 'Violation' && item['is_compliant'] == true) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  final name = (item['product_name']?.toString() ?? '').toLowerCase();
                  final maker = (item['manufacturer']?.toString() ?? '').toLowerCase();
                  return name.contains(query) || maker.contains(query);
                }).toList();

                // Collapse duplicate scans under one item with a count badge
                final collapsed = <String, _CollapsedRecord>{};
                for (final item in filtered) {
                  final key = _recordKey(item);
                  final existing = collapsed[key];
                  if (existing == null) {
                    collapsed[key] = _CollapsedRecord(item: item, count: 1, key: key);
                  } else {
                    collapsed[key] = _CollapsedRecord(
                      item: existing.item,
                      count: existing.count + 1,
                      key: key,
                    );
                  }
                }
                final groupedList = collapsed.values.toList();

                if (groupedList.isEmpty) {
                  return RefreshIndicator(
                    color: c.brand,
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        EmptyState(
                          icon: _activeFilter == 'Violation'
                              ? Icons.verified_outlined
                              : Icons.assignment_outlined,
                          title: query.isNotEmpty
                              ? 'No matching products'
                              : _activeFilter == 'Violation'
                                  ? 'No violations recorded'
                                  : 'No inspections yet',
                          message: query.isNotEmpty
                              ? 'Try a different product or manufacturer name.'
                              : 'Your scanned products will appear here after analysis.',
                          actionLabel: query.isNotEmpty ? 'Clear Search' : 'Scan Label',
                          onAction: query.isNotEmpty
                              ? () => _searchController.clear()
                              : () => Navigator.of(context).pushNamed('/scan'),
                        ),
                      ],
                    ),
                  );
                }

                // Group by date label
                final dateSections = <String, List<_CollapsedRecord>>{};
                for (final rec in groupedList) {
                  final dt = DateTime.tryParse(rec.item['inspected_at']?.toString() ?? '')?.toLocal();
                  final label = _dateSectionLabel(dt);
                  dateSections.putIfAbsent(label, () => []).add(rec);
                }

                return RefreshIndicator(
                  color: c.brand,
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    children: [
                      Text(
                        '${groupedList.length} ${groupedList.length == 1 ? 'product' : 'products'} · swipe left to delete, right to share',
                        style: AppTypography.mono(fontSize: 11.5, color: c.ink3),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final entry in dateSections.entries) ...[
                        _DateGroupLabel(label: entry.key),
                        const SizedBox(height: AppSpacing.xs),
                        VeriqoPanel(
                          padding: EdgeInsets.zero,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.card - 1),
                            child: Column(
                              children: [
                                for (int i = 0; i < entry.value.length; i++) ...[
                                  if (i > 0) Divider(height: 1, color: c.hairline),
                                  _SwipeableHistoryRow(
                                    record: entry.value[i],
                                    onShare: () => _shareInspection(entry.value[i].item),
                                    onDelete: () => _deleteRecord(entry.value[i].key),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _dateSectionLabel(DateTime? dt) {
    if (dt == null) return 'Earlier';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}

class _CollapsedRecord {
  const _CollapsedRecord({
    required this.item,
    required this.count,
    required this.key,
  });

  final Map<String, dynamic> item;
  final int count;
  final String key;
}

class _SwipeableHistoryRow extends StatelessWidget {
  const _SwipeableHistoryRow({
    required this.record,
    required this.onShare,
    required this.onDelete,
  });

  final _CollapsedRecord record;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Dismissible(
      key: ValueKey('history_${record.key}'),
      background: Container(
        color: c.infoContainer,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.share_outlined, color: c.onInfoContainer, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Share',
              style: AppTypography.ui(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.onInfoContainer,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: c.violationContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Delete',
              style: AppTypography.ui(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.onViolationContainer,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.delete_outline_rounded, color: c.onViolationContainer, size: 20),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onShare();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
      child: _InspectionHistoryTile(
        inspection: record.item,
        duplicateCount: record.count,
        showThumbnail: true,
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          VeriqoPanel(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: c.brandContainer,
                  child: Icon(Icons.person_outlined, color: c.onBrandContainer),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VERIQO User',
                        style: AppTypography.ui(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Product compliance inspector',
                        style: AppTypography.ui(fontSize: 13, color: c.ink2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          VeriqoPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(Icons.history_outlined, color: c.ink),
              title: Text(
                'Inspection history',
                style: AppTypography.ui(fontWeight: FontWeight.w600, color: c.ink),
              ),
              subtitle: Text(
                'Review your previous inspections',
                style: AppTypography.ui(fontSize: 12.5, color: c.ink3),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: c.ink3),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RecordsScreen(title: 'Inspection History'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// INSPECTION REPORT (ANALYSIS RESULT SCREEN)
// ======================================================

class AnalysisResultScreen extends StatefulWidget {
  const AnalysisResultScreen({
    super.key,
    required this.analysis,
    required this.ocrText,
    this.primaryImage,
    this.imageUrl,
    this.inspectionId,
    this.apiService,
    this.initialSaved = false,
  });

  final ComplianceAnalysis analysis;
  final String ocrText;
  final XFile? primaryImage;
  final String? imageUrl;
  final String? inspectionId;
  final ConsumerIssueApiService? apiService;
  final bool initialSaved;

  @override
  State<AnalysisResultScreen> createState() => _AnalysisResultScreenState();
}

class _AnalysisResultScreenState extends State<AnalysisResultScreen> {
  late bool _isSaved;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.initialSaved;
  }

  ComplianceAnalysis get analysis => widget.analysis;
  String get ocrText => widget.ocrText;
  XFile? get primaryImage => widget.primaryImage;
  String? get imageUrl => widget.imageUrl;
  String? get inspectionId => widget.inspectionId;
  ConsumerIssueApiService? get apiService => widget.apiService;

  Future<void> _reportViolation(BuildContext context) async {
    final clientService = apiService ?? ConsumerIssueApiService();
    final token = clientService.getToken();
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication required. Please sign in to report a violation.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog<ConsumerIssueReport>(
      context: context,
      builder: (_) => ReportViolationDialog(
        analysis: analysis,
        inspectionId: inspectionId,
        ocrText: ocrText,
        apiService: clientService,
      ),
    );
  }

  Future<void> _saveReport(BuildContext context) async {
    if (_isSaving || _isSaved) return;
    setState(() => _isSaving = true);
    try {
      await SupabaseService().saveInspectionReport(
        analysis: analysis,
        ocrText: ocrText,
        primaryImage: primaryImage,
        imageUrl: imageUrl,
      );

      if (!mounted) return;
      setState(() {
        _isSaved = true;
        _isSaving = false;
      });
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(content: Text('Inspection report saved to history.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text('Could not save inspection report: $error')),
      );
    }
  }

  void _shareOrExport(BuildContext context) {
    final buf = StringBuffer()
      ..writeln('VERIQO LEGAL METROLOGY AUDIT REPORT')
      ..writeln('Product: ${analysis.productName.isNotEmpty ? analysis.productName : "Unknown"}')
      ..writeln('Status: ${analysis.isCompliant ? "Compliant" : "Violations / Review Required"}')
      ..writeln('MRP: ${analysis.mrp.isNotEmpty ? analysis.mrp : "Not found on label"}')
      ..writeln('Net Quantity: ${analysis.netQuantity.isNotEmpty ? analysis.netQuantity : "Not found on label"}')
      ..writeln('Manufacturer: ${analysis.manufacturer.isNotEmpty ? analysis.manufacturer : "Not found on label"}')
      ..writeln('Packing Date: ${analysis.packingDate.isNotEmpty ? analysis.packingDate : "Not found on label"}')
      ..writeln('Customer Care: ${analysis.customerCare.isNotEmpty ? analysis.customerCare : "Not found on label"}');
    if (analysis.possibleIssues.isNotEmpty) {
      buf.writeln('\nIssues:');
      for (final issue in analysis.possibleIssues) {
        buf.writeln('- ${issue.title}: ${issue.description}');
      }
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Audit certificate copied to clipboard.')),
    );
  }

  String? _ruleForField(String keyword) {
    for (final issue in analysis.possibleIssues) {
      final combined = '${issue.title} ${issue.description}'.toLowerCase();
      if (combined.contains(keyword) && issue.ruleNumbers.isNotEmpty) {
        return issue.ruleNumbers.first;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final productName = analysis.productName.isNotEmpty
        ? analysis.productName
        : 'Unknown Product';
    final hasMissing = analysis.missingInformation.isNotEmpty;
    final hasIssues = analysis.possibleIssues.isNotEmpty;
    final isClean = !hasMissing && !hasIssues;

    final StatusKind verdictKind = isClean
        ? StatusKind.compliant
        : hasIssues
            ? StatusKind.violation
            : StatusKind.needsReview;
    final String verdictTitle = isClean
        ? 'Compliant'
        : hasIssues
            ? 'Violations Detected'
            : 'Review Required';
    final String statusLabel = isClean
        ? 'Compliant'
        : hasIssues
            ? 'Violation'
            : 'Needs review';

    final now = DateTime.now();
    final timestamp =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inspection Report'),
        actions: [
          if (!_isSaved)
            TextButton.icon(
              onPressed: _isSaving ? null : () => _saveReport(context),
              icon: _isSaving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(_isSaving ? 'Saving' : 'Save'),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: StatusChip(
                compact: true,
                label: 'Saved',
                kind: StatusKind.compliant,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VerdictHeader(
                verdictTitle: verdictTitle,
                statusLabel: statusLabel,
                statusKind: verdictKind,
                productName: productName,
                manufacturer: analysis.manufacturer,
                timestampLabel: 'Inspected $timestamp',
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
                    DeclarationRow(
                      label: 'Maximum Retail Price (MRP)',
                      value: analysis.mrp,
                      ruleReference: _ruleForField('mrp') ?? _ruleForField('price'),
                    ),
                    Divider(height: 1, color: c.hairline),
                    DeclarationRow(
                      label: 'Net Quantity',
                      value: analysis.netQuantity,
                      ruleReference: _ruleForField('quantity') ?? _ruleForField('weight'),
                    ),
                    Divider(height: 1, color: c.hairline),
                    DeclarationRow(
                      label: 'Manufacturer / Packer',
                      value: analysis.manufacturer,
                      ruleReference: _ruleForField('manufacturer'),
                    ),
                    Divider(height: 1, color: c.hairline),
                    DeclarationRow(
                      label: 'Registered Address',
                      value: analysis.address,
                      ruleReference: _ruleForField('address'),
                    ),
                    Divider(height: 1, color: c.hairline),
                    DeclarationRow(
                      label: 'Month & Year of Packing',
                      value: analysis.packingDate,
                      ruleReference: _ruleForField('date') ?? _ruleForField('pack'),
                    ),
                    Divider(height: 1, color: c.hairline),
                    DeclarationRow(
                      label: 'Customer Care Details',
                      value: analysis.customerCare,
                      ruleReference: _ruleForField('care') ?? _ruleForField('helpline'),
                    ),
                  ],
                ),
              ),

              if (hasMissing) ...[
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Missing Declarations'),
                const SizedBox(height: AppSpacing.sm),
                VeriqoPanel(
                  backgroundColor: c.needsReviewContainer.withValues(alpha: 0.55),
                  borderColor: c.needsReview.withValues(alpha: 0.3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < analysis.missingInformation.length; i++) ...[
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
                                analysis.missingInformation[i],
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

              if (hasIssues) ...[
                const SizedBox(height: AppSpacing.xl),
                SectionHeader(
                  title: 'Flagged Compliance Issues (${analysis.possibleIssues.length})',
                ),
                const SizedBox(height: AppSpacing.sm),
                for (int i = 0; i < analysis.possibleIssues.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _IssueCard(issue: analysis.possibleIssues[i]),
                ],
              ],

              const SizedBox(height: AppSpacing.xl),
              // LEGAL LENS CARD
              _LegalLensCard(
                isClean: isClean,
                hasIssues: hasIssues,
                hasMissing: hasMissing,
                issueCount: analysis.possibleIssues.length,
                missingCount: analysis.missingInformation.length,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.hairline)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md + MediaQuery.paddingOf(context).bottom,
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('report_violation_button'),
                onPressed: () => _reportViolation(context),
                style: FilledButton.styleFrom(
                  backgroundColor: hasIssues ? c.violation : c.brand,
                  foregroundColor: hasIssues ? c.onViolationSolid : c.onBrand,
                ),
                icon: const Icon(Icons.gavel_outlined, size: 18),
                label: const Text('Submit Complaint'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _shareOrExport(context),
              icon: const Icon(Icons.ios_share_outlined, size: 18),
              label: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({required this.issue});
  final ComplianceIssue issue;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final severity = SeverityBadge.fromString(
      issue.verificationStatus == LegalVerificationStatus.legallyVerified
          ? 'critical'
          : issue.severity,
    );

    final statusLabel = switch (issue.verificationStatus) {
      LegalVerificationStatus.legallyVerified => 'Legally Verified',
      LegalVerificationStatus.possibleConcern => 'Possible Concern',
      LegalVerificationStatus.cannotDetermine => 'Cannot Determine',
      LegalVerificationStatus.generalObservation => 'Observation',
    };

    final ruleNumbers = issue.ruleNumbers.where((r) => r.trim().isNotEmpty).toList();
    final hasEvidence = (issue.ocrEvidence ?? '').trim().isNotEmpty;
    final hasBasis = (issue.legalBasis ?? '').trim().isNotEmpty;

    return VeriqoPanel(
      backgroundColor: severity == SeverityLevel.minor ? c.sunken : c.surface,
      borderColor: severity == SeverityLevel.critical
          ? c.violation.withValues(alpha: 0.45)
          : c.hairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SeverityBadge(severity: severity),
              Text(
                statusLabel,
                style: AppTypography.ui(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.ink3,
                ),
              ),
              for (final rule in ruleNumbers)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.sunken,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: c.hairline),
                  ),
                  child: Text(
                    rule,
                    style: AppTypography.mono(fontSize: 11, color: c.ink2),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            issue.title.isNotEmpty ? issue.title : 'Compliance Issue',
            style: AppTypography.ui(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            issue.description,
            style: AppTypography.ui(fontSize: 14, color: c.ink2),
          ),
          if (hasBasis || hasEvidence) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: c.sunken,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: c.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasBasis)
                    Text(
                      'Basis: ${issue.legalBasis}',
                      style: AppTypography.ui(fontSize: 12.5, color: c.ink2),
                    ),
                  if (hasEvidence) ...[
                    if (hasBasis) const SizedBox(height: AppSpacing.xs),
                    Text(
                      'OCR: "${issue.ocrEvidence}"',
                      style: AppTypography.mono(fontSize: 12, color: c.ink),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegalLensCard extends StatelessWidget {
  const _LegalLensCard({
    required this.isClean,
    required this.hasIssues,
    required this.hasMissing,
    required this.issueCount,
    required this.missingCount,
  });

  final bool isClean;
  final bool hasIssues;
  final bool hasMissing;
  final int issueCount;
  final int missingCount;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final summary = isClean
        ? 'All six core mandatory declarations under Rule 6 of the Legal Metrology (Packaged Commodities) Rules, 2011 appear present.'
        : 'Found $issueCount potential rule ${issueCount == 1 ? 'issue' : 'issues'} and $missingCount missing ${missingCount == 1 ? 'declaration' : 'declarations'}.';

    final meaning = isClean
        ? 'The label provides consumers with transparent pricing, quantity, and manufacturer traceability.'
        : 'Missing or non-compliant declarations can obscure unit pricing or hinder consumer redressal under Indian law.';

    final whatToDo = isClean
        ? 'No further action needed. Keep this report in your history for reference.'
        : 'Verify the physical package directly. If a declaration is genuinely absent or dual-MRP is present, submit a complaint below.';

    return VeriqoPanel(
      backgroundColor: c.sunken,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.balance_outlined, size: 18, color: c.brand),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Legal Lens',
                  style: AppTypography.display(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _LensRow(label: 'Summary', text: summary),
          const SizedBox(height: AppSpacing.sm),
          _LensRow(label: 'What it means', text: meaning),
          const SizedBox(height: AppSpacing.sm),
          _LensRow(label: 'What to do', text: whatToDo),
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
                  style: AppTypography.ui(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: c.ink3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LensRow extends StatelessWidget {
  const _LensRow({required this.label, required this.text});
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.mono(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: c.brand,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          text,
          style: AppTypography.ui(fontSize: 14, color: c.ink2),
        ),
      ],
    );
  }
}

// ======================================================
// SCAN SCREEN
// ======================================================

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer();
  final GeminiAIAnalysisService _aiAnalysisService = GeminiAIAnalysisService(
    apiKey: const String.fromEnvironment('GEMINI_API_KEY', defaultValue: ''),
  );
  final LegalRulesRetrievalService _legalRulesRetrievalService =
      LegalRulesRetrievalService();

  final List<XFile> _capturedImages = [];
  final Map<String, String> _ocrResultsByImagePath = {};
  String extractedText = 'No text detected yet.';
  bool _isProcessingOcr = false;
  bool _isAnalyzing = false;
  int _analysisStage = 0; // 0 idle, 1 reading label, 2 checking rules, 3 legal lens
  bool _ocrExpanded = false;

  Future<void> runOcrOnImage(XFile image) async {
    try {
      setState(() {
        _isProcessingOcr = true;
      });

      final inputImage = InputImage.fromFilePath(image.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      final text = recognizedText.text.trim();

      if (!mounted) return;

      setState(() {
        extractedText = text.isNotEmpty
            ? text
            : 'No text detected in this image.';
        _ocrResultsByImagePath[image.path] = extractedText;
        _isProcessingOcr = false;
      });
      debugPrint(
        'OCR result collected for ${image.path}: ${extractedText.length} characters',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        extractedText = 'OCR failed for this image.';
        _ocrResultsByImagePath[image.path] = extractedText;
        _isProcessingOcr = false;
      });
      debugPrint('OCR failed for ${image.path}: $e');
    }
  }

  Future<void> analyzeProduct() async {
    if (_isAnalyzing) return;

    if (_capturedImages.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please capture a product image with readable label text first.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _analysisStage = 1;
    });

    try {
      for (final image in _capturedImages) {
        await runOcrOnImage(image);
      }

      if (mounted) setState(() => _analysisStage = 2);

      final combinedText = _capturedImages
          .asMap()
          .entries
          .map((entry) {
            final imageNumber = entry.key + 1;
            final image = entry.value;
            final imageText =
                _ocrResultsByImagePath[image.path] ??
                'No OCR result collected for this image.';
            return '===== IMAGE $imageNumber =====\n$imageText';
          })
          .join('\n\n');

      var legalContext = '';
      try {
        final retrievedRules =
            await _legalRulesRetrievalService.retrieveLegalContext(combinedText);
        legalContext = retrievedRules.formatted;
      } catch (error, stackTrace) {
        debugPrint('RAG: retrieval failed; using Gemini fallback = $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      if (mounted) setState(() => _analysisStage = 3);

      final result = await _aiAnalysisService.analyzeProductLabel(
        combinedText,
        legalContext: legalContext,
      );

      var savedToHistory = false;
      try {
        await SupabaseService().saveInspectionReport(
          analysis: result,
          ocrText: combinedText,
          primaryImage: _capturedImages.first,
        );
        savedToHistory = true;
      } catch (e) {
        debugPrint('Auto-save inspection report failed: $e');
      }

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AnalysisResultScreen(
            analysis: result,
            ocrText: combinedText,
            primaryImage: _capturedImages.first,
            initialSaved: savedToHistory,
          ),
        ),
      );
    } on AIAnalysisException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Something went wrong while analyzing the product. Please try again.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          _analysisStage = 0;
        });
      }
    }
  }

  Future<void> captureImage({ImageSource source = ImageSource.camera}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _capturedImages.add(image);
      });

      await runOcrOnImage(image);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image captured. Add another angle or tap Analyze.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('IMAGE CAPTURE ERROR: $e');
    }
  }

  String get _combinedOcrLower {
    final all = _ocrResultsByImagePath.values.join('\n').toLowerCase();
    return all.isNotEmpty ? all : extractedText.toLowerCase();
  }

  bool _hasDeclaration(List<String> keywords) {
    final text = _combinedOcrLower;
    if (text == 'no text detected yet.') return false;
    return keywords.any((kw) => text.contains(kw));
  }

  @override
  void dispose() {
    _textRecognizer.close();
    _aiAnalysisService.dispose();
    _legalRulesRetrievalService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final previewImage = _capturedImages.isEmpty ? null : _capturedImages.last;
    final canPop = Navigator.of(context).canPop();

    final declarations = [
      ('MRP', _hasDeclaration(['mrp', '₹', 'rs.', 'rs ', 'incl. of all taxes'])),
      ('Net Qty', _hasDeclaration(['net wt', 'net qty', 'net quantity', 'g ', 'gm', 'ml', 'kg', 'litre'])),
      ('Pack Date', _hasDeclaration(['pkd', 'packed', 'mfg', 'best before', 'use by', 'exp'])),
      ('Manufacturer', _hasDeclaration(['mfd by', 'manufactured', 'marketed by', 'packed by', 'ltd', 'pvt'])),
      ('Address', _hasDeclaration(['road', 'street', 'plot', 'sector', 'industrial', 'pin', 'india'])),
      ('Customer Care', _hasDeclaration(['customer care', 'toll free', '1800', 'helpline', 'email', '@'])),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: c.ink),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: const Text('Scan Label'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            ScanFrame(
              height: 240,
              badgeText: _capturedImages.isEmpty
                  ? 'READY'
                  : '${_capturedImages.length} ${_capturedImages.length == 1 ? 'ANGLE' : 'ANGLES'}',
              child: previewImage != null
                  ? FutureBuilder<Uint8List>(
                      future: previewImage.readAsBytes(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(color: Color(0xFFF4F1EA)),
                          );
                        }
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        );
                      },
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0x22F4F1EA),
                            shape: BoxShape.circle,
                            border: Border.all(color: c.brassFill.withValues(alpha: 0.7)),
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            color: Color(0xFFF4F1EA),
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Align package declarations inside frame',
                          style: AppTypography.ui(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFF4F1EA),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'MRP · Net Quantity · Dates · Address',
                          style: AppTypography.mono(
                            fontSize: 11.5,
                            color: const Color(0xFFA9B9B4),
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: AppSpacing.md),

            // HORIZONTAL REQUIRED DECLARATIONS STRIP
            Text(
              'Required declarations',
              style: AppTypography.ui(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.ink2,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: declarations.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final (label, detected) = declarations[index];
                  return AnimatedSwitcher(
                    duration: AppMotion.effective(context, AppMotion.fast),
                    child: StatusChip(
                      key: ValueKey('${label}_$detected'),
                      compact: true,
                      label: label,
                      kind: detected ? StatusKind.compliant : StatusKind.neutral,
                    ),
                  );
                },
              ),
            ),

            // MULTI-ANGLE THUMBNAIL TRAY
            if (_capturedImages.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _capturedImages.length,
                  separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final file = _capturedImages[index];
                    return Stack(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.input),
                            border: Border.all(
                              color: index == _capturedImages.length - 1
                                  ? c.brassFill
                                  : c.hairline,
                              width: index == _capturedImages.length - 1 ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: FutureBuilder<Uint8List>(
                            future: file.readAsBytes(),
                            builder: (context, snap) {
                              if (!snap.hasData) return const SizedBox.shrink();
                              return Image.memory(snap.data!, fit: BoxFit.cover);
                            },
                          ),
                        ),
                        Positioned(
                          bottom: 3,
                          left: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0A1312),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '#${index + 1}',
                              style: AppTypography.mono(
                                fontSize: 10,
                                color: const Color(0xFFF4F1EA),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // CAMERA / GALLERY CONTROLS
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => captureImage(source: ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 19),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => captureImage(source: ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 19),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // PRIMARY ANALYZE BUTTON (disabled until >= 1 image)
            FilledButton.icon(
              onPressed: (!_isAnalyzing && !_isProcessingOcr && _capturedImages.isNotEmpty)
                  ? analyzeProduct
                  : null,
              icon: _isAnalyzing
                  ? SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.ink3,
                      ),
                    )
                  : const Icon(Icons.document_scanner_outlined, size: 19),
              label: Text(
                _isAnalyzing ? 'Analyzing Label...' : 'Analyze',
              ),
            ),

            // 3 NAMED ANALYSIS STAGES
            if (_isAnalyzing) ...[
              const SizedBox(height: AppSpacing.md),
              _AnalysisStagesPanel(currentStage: _analysisStage),
            ],

            const SizedBox(height: AppSpacing.md),

            // COLLAPSIBLE MONO OCR PANEL
            VeriqoPanel(
              backgroundColor: c.sunken,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _ocrExpanded = !_ocrExpanded),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.terminal_rounded, size: 17, color: c.ink2),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _isProcessingOcr
                                  ? 'Reading label text...'
                                  : 'OCR Extracted Text',
                              style: AppTypography.ui(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                          if (_isProcessingOcr)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            Icon(
                              _ocrExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: c.ink2,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_ocrExpanded) ...[
                    Divider(height: 1, color: c.hairline),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 160),
                        child: SingleChildScrollView(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              extractedText,
                              style: AppTypography.mono(fontSize: 12.5, color: c.ink2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalysisStagesPanel extends StatelessWidget {
  const _AnalysisStagesPanel({required this.currentStage});
  final int currentStage;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const stages = [
      (1, 'Reading label'),
      (2, 'Checking rules'),
      (3, 'Legal Lens summary'),
    ];

    return VeriqoPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < stages.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Builder(
              builder: (context) {
                final (stageNum, label) = stages[i];
                final done = currentStage > stageNum;
                final active = currentStage == stageNum;
                return Row(
                  children: [
                    if (done)
                      StatusGlyph(
                        kind: StatusKind.compliant,
                        color: c.compliant,
                        innerColor: c.surface,
                        size: 16,
                      )
                    else if (active)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.brand,
                        ),
                      )
                    else
                      StatusGlyph(
                        kind: StatusKind.neutral,
                        color: c.ink3,
                        innerColor: c.surface,
                        size: 16,
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      label,
                      style: AppTypography.ui(
                        fontSize: 13.5,
                        fontWeight: active || done ? FontWeight.w600 : FontWeight.w400,
                        color: active || done ? c.ink : c.ink3,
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
