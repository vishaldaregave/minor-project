import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../theme/veriqo_theme.dart';
import '../../widgets/officer_tag.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import 'inspection_details_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const pageSize = 10;
  late Future<List<_Product>> future;
  final search = TextEditingController();
  String filter = 'All';
  int page = 0;

  @override
  void initState() {
    super.initState();
    future = loadProducts();
    search.addListener(() => setState(() => page = 0));
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<List<_Product>> loadProducts() async {
    final result = await Supabase.instance.client
        .from('inspections')
        .select(
          'product_name, mrp, net_quantity, manufacturer, address, packing_date, customer_care, ai_report, image_url, inspected_at, is_compliant, missing_information, possible_issues',
        )
        .order('inspected_at', ascending: false)
        .limit(500);
    final grouped = <String, _Product>{};
    for (final record in List<Map<String, dynamic>>.from(result)) {
      final name = _value(record['product_name'], 'Unnamed product');
      final maker = _value(record['manufacturer'], 'Manufacturer unavailable');
      final key = '${name.toLowerCase()}|${maker.toLowerCase()}';
      final old = grouped[key];
      grouped[key] = old == null
          ? _Product(
              name: name,
              maker: maker,
              count: 1,
              issues: _issueCount(record['possible_issues']),
              latest: record,
            )
          : old.copy(
              count: old.count + 1,
              issues: old.issues + _issueCount(record['possible_issues']),
            );
    }
    return grouped.values.toList();
  }

  List<_Product> filtered(List<_Product> products) {
    final term = search.text.trim().toLowerCase();
    return products.where((product) {
      final textMatch = term.isEmpty ||
          product.name.toLowerCase().contains(term) ||
          product.maker.toLowerCase().contains(term);
      final compliant = product.latest['is_compliant'] == true;
      final statusMatch =
          filter == 'All' || (filter == 'Compliant' ? compliant : !compliant);
      return textMatch && statusMatch;
    }).toList();
  }

  Future<void> refresh() async {
    setState(() => future = loadProducts());
    await future;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Flexible(child: Text('Products', overflow: TextOverflow.ellipsis)),
            SizedBox(width: AppSpacing.sm),
            OfficerTag(),
          ],
        ),
        actions: [
          IconButton(
            onPressed: refresh,
            tooltip: 'Refresh products',
            icon: Icon(Icons.refresh_outlined, color: c.ink2),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<_Product>>(
          future: future,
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
                  title: 'Could not load products',
                  message: snapshot.error.toString(),
                  onRetry: refresh,
                ),
              );
            }
            final list = filtered(snapshot.data ?? const []);
            final pages = list.isEmpty ? 1 : (list.length / pageSize).ceil();
            final current = page.clamp(0, pages - 1);
            return _ProductPage(
              products: list.skip(current * pageSize).take(pageSize).toList(),
              total: list.length,
              page: current,
              pages: pages,
              search: search,
              filter: filter,
              onFilter: (value) => setState(() {
                filter = value;
                page = 0;
              }),
              onPage: (value) => setState(() => page = value),
              onRefresh: refresh,
            );
          },
        ),
      ),
    );
  }
}

class _Product {
  const _Product({
    required this.name,
    required this.maker,
    required this.count,
    required this.issues,
    required this.latest,
  });
  final String name;
  final String maker;
  final int count;
  final int issues;
  final Map<String, dynamic> latest;

  _Product copy({required int count, required int issues}) => _Product(
        name: name,
        maker: maker,
        count: count,
        issues: issues,
        latest: latest,
      );
}

class _ProductPage extends StatelessWidget {
  const _ProductPage({
    required this.products,
    required this.total,
    required this.page,
    required this.pages,
    required this.search,
    required this.filter,
    required this.onFilter,
    required this.onPage,
    required this.onRefresh,
  });
  final List<_Product> products;
  final int total;
  final int page;
  final int pages;
  final TextEditingController search;
  final String filter;
  final ValueChanged<String> onFilter;
  final ValueChanged<int> onPage;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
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
              const AuthorityTabStrip(active: AuthoritySection.products),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: search,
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
                          selected: filter == f,
                          showCheckmark: false,
                          onSelected: (_) => onFilter(f),
                        ),
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '$total products',
                      style: AppTypography.mono(fontSize: 12, color: c.ink3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (products.isEmpty)
                const EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products found',
                  message: 'Adjust your search or status filter.',
                )
              else
                VeriqoPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (int i = 0; i < products.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: c.hairline),
                        _ProductListRow(product: products[i]),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: page > 0 ? () => onPage(page - 1) : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    '${page + 1} / $pages',
                    style: AppTypography.mono(fontSize: 12.5, color: c.ink2),
                  ),
                  IconButton(
                    onPressed: page + 1 < pages ? () => onPage(page + 1) : null,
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

class _ProductListRow extends StatelessWidget {
  const _ProductListRow({required this.product});
  final _Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final compliant = product.latest['is_compliant'] == true;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InspectionDetailsScreen(inspection: product.latest),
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
                      product.name,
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
                      '${product.maker} · ${product.count} scans · ${product.issues} issues',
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

String _value(Object? raw, String fallback) {
  final text = raw?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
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
