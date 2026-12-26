import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../sheets/catalog_sheets.dart';
import '../widgets/chrome_widgets.dart';
import '../widgets/common_ui.dart';

class ItemsScreen extends StatelessWidget {
  const ItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final bottomPad = MediaQuery.of(context).padding.bottom + 170.0;

    final visibleCategories = pos.itemsCategoryFilter == 'all'
        ? pos.categories
        : pos.categories
            .where((CategoryModel c) => c.id == pos.itemsCategoryFilter)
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
                      _ItemManageRow(
                        product: prods[i],
                        onTap: () => showProductFormSheet(
                          context,
                          editingProduct: prods[i],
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

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverGlassAppBar(
          title: 'الأصناف',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              M3PillButton.outlined(
                label: 'الأقسام',
                icon: Symbols.category_rounded,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                fontSize: 12.5,
                iconSize: 17,
                onPressed: () => showManageCategoriesSheet(context),
              ),
              const SizedBox(width: 8),
              M3PillButton.primary(
                label: 'صنف جديد',
                icon: Symbols.add_rounded,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                fontSize: 12.5,
                iconSize: 17,
                onPressed: () => showProductFormSheet(context),
              ),
            ],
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
                              selected: pos.itemsCategoryFilter == 'all',
                              onTap: () => pos.setItemsCategoryFilter('all'),
                            ),
                            for (final cat in pos.categories) ...<Widget>[
                              const SizedBox(width: 8),
                              M3FilterChip(
                                label: cat.name,
                                selected: pos.itemsCategoryFilter == cat.id,
                                onTap: () => pos.setItemsCategoryFilter(cat.id),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (sections.isNotEmpty)
                      ...sections
                    else if (pos.categories.isEmpty)
                      M3EmptyState(
                        icon: Symbols.category_rounded,
                        title: 'أضف أول قسم للبدء في تسجيل الأصناف',
                        actionLabel: 'إدارة الأقسام',
                        actionIcon: Symbols.add_rounded,
                        onAction: () => showManageCategoriesSheet(context),
                      )
                    else if (pos.products.isEmpty)
                      M3EmptyState(
                        icon: Symbols.add_box_rounded,
                        title: 'لا توجد أصناف، اضغط على "صنف جديد" للإضافة',
                        actionLabel: 'صنف جديد',
                        actionIcon: Symbols.add_rounded,
                        onAction: () => showProductFormSheet(context),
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
    );
  }
}

class _ItemManageRow extends StatelessWidget {
  const _ItemManageRow({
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
            const SizedBox(width: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  AppFormatters.formatMoney(product.pricePerUnit),
                  style: AppTextStyles.num(
                    size: 15.5,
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
                const SizedBox(width: 8),
                const Icon(
                  Symbols.edit_rounded,
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
