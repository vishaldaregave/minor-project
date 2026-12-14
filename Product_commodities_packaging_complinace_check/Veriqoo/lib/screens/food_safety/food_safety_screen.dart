import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/food_safety_api_service.dart';
import '../../theme/veriqo_theme.dart';
import '../../widgets/pulse_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';

/// Screen for LabelLens: Food Safety, Additives, and EFSA Nutrition Analysis.
class FoodSafetyScreen extends StatefulWidget {
  const FoodSafetyScreen({super.key});

  @override
  State<FoodSafetyScreen> createState() => _FoodSafetyScreenState();
}

class _FoodSafetyScreenState extends State<FoodSafetyScreen> {
  final _apiService = FoodSafetyApiService();
  final _textController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _textRecognizer = TextRecognizer();

  bool _isLoading = false;
  String? _errorMessage;
  FoodSafetyAnalysisResult? _result;
  Uint8List? _selectedImageBytes;

  @override
  void dispose() {
    _textController.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _analyseText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an ingredient list or snap a label photo.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _apiService.analyseText(text);
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndAnalyseImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        _isLoading = true;
        _errorMessage = null;
      });

      String ocrText = '';
      try {
        final inputImage = InputImage.fromFilePath(picked.path);
        final recognized = await _textRecognizer.processImage(inputImage);
        ocrText = recognized.text.trim();
        if (ocrText.isNotEmpty) {
          _textController.text = ocrText;
        }
      } catch (ocrErr) {
        debugPrint('On-device OCR error: $ocrErr');
      }

      final res = await _apiService.analyseImage(
        bytes,
        filename: picked.name,
        extractedOcrText: ocrText,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Color _scoreColor(AppColors c, int score) {
    if (score >= 75) return c.compliant;
    if (score >= 50) return c.needsReview;
    return c.violation;
  }

  void _showIngredientSheet({
    required String name,
    String? eNumber,
    required String category,
    required String concern,
    required String safeLimit,
    required bool kidsSafe,
    required SeverityLevel severity,
  }) {
    final c = context.appColors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.hairline,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SeverityBadge(severity: severity),
                    if (eNumber != null && eNumber.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.sunken,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: c.hairline),
                        ),
                        child: Text(
                          eNumber.trim(),
                          style: AppTypography.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                    StatusChip(
                      compact: true,
                      label: kidsSafe ? 'Child-safe' : 'Caution for children',
                      kind: kidsSafe ? StatusKind.compliant : StatusKind.needsReview,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  name,
                  style: AppTypography.display(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category,
                  style: AppTypography.ui(fontSize: 13.5, color: c.ink3),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'TOXICOLOGY & CONCERN',
                  style: AppTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.brand,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  concern.isNotEmpty
                      ? concern
                      : 'No adverse toxicological flag identified at standard food-grade levels.',
                  style: AppTypography.ui(fontSize: 14, color: c.ink),
                ),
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
                      Text(
                        'Acceptable Daily Intake / Safe Limit',
                        style: AppTypography.ui(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.ink2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        safeLimit,
                        style: AppTypography.mono(fontSize: 13.5, color: c.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Source: EFSA OpenFoodTox Chemical Hazards Database · Indicative, not medical advice.',
                  style: AppTypography.ui(fontSize: 12, color: c.ink3),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Safety'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.sunken,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: c.hairline),
                ),
                child: Text(
                  'EFSA 3,175+',
                  style: AppTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.ink2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            // ONE CLEAN INPUT SURFACE
            VeriqoPanel(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ingredient & Additive Lens',
                    style: AppTypography.display(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Paste an ingredient list or capture a nutrition label to screen against EFSA OpenFoodTox.',
                    style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _textController,
                    maxLines: 3,
                    style: AppTypography.ui(fontSize: 14, color: c.ink),
                    decoration: InputDecoration(
                      hintText:
                          'e.g. Sugar, Vegetable oil, Tartrazine (E102), Sodium benzoate (E211)...',
                      fillColor: c.canvas,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Secondary actions: Camera & Gallery
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () => _pickAndAnalyseImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () => _pickAndAnalyseImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: _isLoading ? null : _analyseText,
                    icon: _isLoading
                        ? SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.onBrand,
                            ),
                          )
                        : const Icon(Icons.biotech_outlined, size: 19),
                    label: Text(
                      _isLoading ? 'Screening Ingredients...' : 'Analyze Ingredients',
                    ),
                  ),
                ],
              ),
            ),

            if (_selectedImageBytes != null) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Image.memory(
                  _selectedImageBytes!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],

            if (_isLoading) ...[
              const SizedBox(height: AppSpacing.lg),
              const SkeletonList(itemCount: 3),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              ErrorState(
                title: 'Food safety analysis failed',
                message: _errorMessage!,
                onRetry: _analyseText,
              ),
            ],

            if (_result != null && !_isLoading) ...[
              const SizedBox(height: AppSpacing.xl),
              _buildResultsView(context, _result!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultsView(BuildContext context, FoodSafetyAnalysisResult res) {
    final c = context.appColors;
    final kidsColor = _scoreColor(c, res.kidsScore);
    final healthColor = _scoreColor(c, res.healthScore);

    final kidsFactors = <String>[
      if (res.harmfulAdditives.isNotEmpty)
        '${res.harmfulAdditives.length} flagged additive(s): ${res.harmfulAdditives.map((e) => e.eNumber ?? e.name).take(3).join(', ')}'
      else
        'No high-concern synthetic additives detected.',
      if (res.novaGroup != null)
        'NOVA Processing Group ${res.novaGroup} (${res.novaGroup! >= 4 ? 'ultra-processed' : 'minimally/moderately processed'}).',
      if (res.overallConcerns.isNotEmpty) res.overallConcerns.first,
      if (res.goodPoints.isNotEmpty) res.goodPoints.first,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // CHILD-SUITABILITY GAUGE + CONTRIBUTING FACTORS
        VeriqoPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PulseRing(
                    percentage: res.kidsScore / 100.0,
                    centerLabel: '${res.kidsScore}',
                    centerSublabel: 'KIDS / 100',
                    size: 100,
                    strokeWidth: 9,
                    ringColor: kidsColor,
                    showBrassTick: false,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Child-Suitability Score',
                          style: AppTypography.display(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          res.kidsVerdict ?? res.summary,
                          style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Text(
                              'Overall Health: ',
                              style: AppTypography.ui(fontSize: 12.5, color: c.ink3),
                            ),
                            Text(
                              '${res.healthScore}/100',
                              style: AppTypography.mono(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: healthColor,
                              ),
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
              const SizedBox(height: AppSpacing.md),
              Text(
                'WHY THIS SCORE',
                style: AppTypography.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: c.brand,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final factor in kidsFactors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: c.ink3,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          factor,
                          style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // SUMMARY
        VeriqoPanel(
          backgroundColor: c.sunken,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Assessment Summary'),
              const SizedBox(height: AppSpacing.xs),
              Text(
                res.summary,
                style: AppTypography.ui(fontSize: 14, color: c.ink2),
              ),
            ],
          ),
        ),

        // FLAGGED ADDITIVES
        if (res.harmfulAdditives.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: 'Flagged Additives (${res.harmfulAdditives.length})',
            subtitle: 'Tap any additive for EFSA toxicology details',
          ),
          const SizedBox(height: AppSpacing.sm),
          VeriqoPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < res.harmfulAdditives.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.hairline),
                  Builder(
                    builder: (context) {
                      final item = res.harmfulAdditives[i];
                      final sev = item.kidsConcern
                          ? SeverityLevel.critical
                          : SeverityLevel.major;
                      return InkWell(
                        onTap: () => _showIngredientSheet(
                          name: item.name,
                          eNumber: item.eNumber,
                          category: 'Food Additive',
                          concern: item.whyHarmful,
                          safeLimit: item.safeLimitPerDay,
                          kidsSafe: !item.kidsConcern,
                          severity: sev,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        SeverityBadge(severity: sev),
                                        if (item.eNumber != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.sunken,
                                              borderRadius: BorderRadius.circular(AppRadius.pill),
                                              border: Border.all(color: c.hairline),
                                            ),
                                            child: Text(
                                              item.eNumber!,
                                              style: AppTypography.mono(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: c.ink,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      item.name,
                                      style: AppTypography.ui(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.whyHarmful,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.ui(fontSize: 13, color: c.ink2),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: c.ink3),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],

        // INGREDIENT LIST WITH E-NUMBER MONO CHIPS & SEVERITY GLYPH
        if (res.ingredients.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Ingredients Breakdown',
            subtitle: 'Tap an ingredient to inspect its safety profile',
          ),
          const SizedBox(height: AppSpacing.sm),
          VeriqoPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < res.ingredients.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.hairline),
                  Builder(
                    builder: (context) {
                      final ing = res.ingredients[i];
                      final (StatusKind kind, Color glyphColor, SeverityLevel sev) =
                          switch (ing.concernLevel) {
                        'harmful' => (StatusKind.violation, c.violation, SeverityLevel.critical),
                        'moderate' => (StatusKind.needsReview, c.needsReview, SeverityLevel.major),
                        _ => (StatusKind.compliant, c.compliant, SeverityLevel.minor),
                      };
                      final eMatch = RegExp(r'\bE\d{3,4}[a-z]?\b', caseSensitive: false)
                          .firstMatch(ing.name)
                          ?.group(0);

                      return InkWell(
                        onTap: () => _showIngredientSheet(
                          name: ing.name,
                          eNumber: eMatch,
                          category: ing.category,
                          concern: ing.note ?? 'Evaluated against EFSA OpenFoodTox.',
                          safeLimit: ing.safeLimit,
                          kidsSafe: ing.kidsSafe,
                          severity: sev,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 54),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                StatusGlyph(
                                  kind: kind,
                                  color: glyphColor,
                                  innerColor: c.surface,
                                  size: 16,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ing.name,
                                        style: AppTypography.ui(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: c.ink,
                                        ),
                                      ),
                                      Text(
                                        ing.category,
                                        style: AppTypography.ui(fontSize: 12, color: c.ink3),
                                      ),
                                    ],
                                  ),
                                ),
                                if (eMatch != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.sunken,
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                      border: Border.all(color: c.hairline),
                                    ),
                                    child: Text(
                                      eMatch.toUpperCase(),
                                      style: AppTypography.mono(fontSize: 11, color: c.ink2),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                ],
                                Icon(Icons.chevron_right_rounded, size: 18, color: c.ink3),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],

        // EFSA ATTRIBUTION & INDICATIVE FOOTNOTE
        const SizedBox(height: AppSpacing.xl),
        VeriqoPanel(
          backgroundColor: c.sunken,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: c.ink3),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Source: EFSA OpenFoodTox (3,175+ chemical hazards). Results are indicative, not medical advice.',
                  style: AppTypography.ui(fontSize: 12, color: c.ink3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
