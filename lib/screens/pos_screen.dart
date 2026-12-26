import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../sheets/add_cart_item_sheet.dart';
import '../widgets/chrome_widgets.dart';
import '../widgets/common_ui.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _headerCollapsed = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final collapsed = _scrollController.offset > 24.0;
    if (collapsed != _headerCollapsed) {
      setState(() => _headerCollapsed = collapsed);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _handleVoiceTap(PosProvider pos) {
    pos.toggleVoiceRecording(
      onNotice: (VoiceResultNotice notice) {
        if (!mounted) return;
        final IconData icon = switch (notice.kind) {
          'mic' => Symbols.mic_rounded,
          'error' => Symbols.mic_off_rounded,
          _ => Symbols.info_rounded,
        };
        AppSnackbar.show(context, notice.message, icon: icon);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final bottomPad = MediaQuery.of(context).padding.bottom + 170.0;

    final visibleCategories = pos.posCategoryFilter == 'all'
        ? pos.categories
        : pos.categories
            .where((CategoryModel c) => c.id == pos.posCategoryFilter)
            .toList();

    final sections = <Widget>[];
    for (final cat in visibleCategories) {
      final prods = pos.productsInCategory(cat.id);
      if (prods.isEmpty) continue;
      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(
                  cat.name,
                  style: AppTextStyles.ar(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              M3Card(
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < prods.length; i++) ...<Widget>[
                      if (i > 0) const M3ListDivider(),
                      _PosProductRow(
                        product: prods[i],
                        onTap: () => showAddCartItemSheet(
                          context,
                          product: prods[i],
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

    return Stack(
      children: <Widget>[
        CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: <Widget>[
            SliverGlassAppBar(
              title: 'الكاشير',
              trailing: HeaderVoiceMicButton(
                recording: pos.isVoiceListening,
                onTap: () => _handleVoiceTap(pos),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (pos.categories.isNotEmpty) ...<Widget>[
                          SizedBox(
                            height: 40,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              children: <Widget>[
                                M3FilterChip(
                                  label: 'الكل',
                                  selected: pos.posCategoryFilter == 'all',
                                  onTap: () => pos.setPosCategoryFilter('all'),
                                ),
                                for (final cat in pos.categories) ...<Widget>[
                                  const SizedBox(width: 8),
                                  M3FilterChip(
                                    label: cat.name,
                                    selected: pos.posCategoryFilter == cat.id,
                                    onTap: () => pos.setPosCategoryFilter(cat.id),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (sections.isNotEmpty)
                          ...sections
                        else if (pos.products.isEmpty)
                          M3EmptyState(
                            icon: Symbols.inventory_2_rounded,
                            title: 'لا توجد أصناف بعد',
                            actionLabel: 'إضافة أصناف',
                            actionIcon: Symbols.add_rounded,
                            onAction: () => pos.setTab(1),
                          )
                        else
                          const M3EmptyState(
                            icon: Symbols.inventory_2_rounded,
                            title: 'لا توجد أصناف في هذا القسم',
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        VoiceRecordingCapsule(
          visible: pos.isVoiceListening,
          headerCollapsed: _headerCollapsed,
          transcript: pos.voiceLiveTranscript,
          soundLevel: pos.voiceSoundLevel,
          onCancel: pos.cancelVoiceRecording,
          onConfirm: pos.confirmVoiceRecording,
        ),
      ],
    );
  }
}

class _PosProductRow extends StatelessWidget {
  const _PosProductRow({
    required this.product,
    required this.onTap,
  });

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(
                product.name,
                style: AppTextStyles.ar(
                  size: 15,
                  weight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  AppFormatters.formatMoney(product.pricePerUnit),
                  style: AppTextStyles.num(
                    size: 16,
                    weight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  product.unitPriceLabel,
                  style: AppTextStyles.ar(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
