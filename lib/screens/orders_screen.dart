import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../sheets/order_detail_sheet.dart';
import '../widgets/chrome_widgets.dart';
import '../widgets/common_ui.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final orders = pos.orders;
    final bottomPad = MediaQuery.of(context).padding.bottom + 170.0;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverGlassAppBar(
          title: 'الفواتير',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${orders.length} فاتورة',
              style: AppTextStyles.num(
                size: 12.5,
                weight: FontWeight.w700,
                color: AppColors.onPrimaryContainer,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
                child: orders.isEmpty
                    ? const M3EmptyState(
                        icon: Symbols.receipt_long_rounded,
                        title: 'لا توجد فواتير مسجلة حتى الآن',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (int i = 0; i < orders.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 12),
                            _OrderHistoryCard(
                              order: orders[i],
                              onTap: () => showOrderDetailSheet(
                                context,
                                order: orders[i],
                              ),
                            ),
                          ],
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

class _OrderHistoryCard extends StatelessWidget {
  const _OrderHistoryCard({
    required this.order,
    required this.onTap,
  });

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cleanInv = AppFormatters.cleanInvoiceNumber(order.invoiceNumber);
    final dtStr = AppFormatters.formatDateTimeEn(order.date);
    final showCustomerRow =
        order.orderType == OrderType.delivery || order.customer.hasData;
    final customerName = order.customer.name.trim().isNotEmpty
        ? order.customer.name.trim()
        : (order.orderType == OrderType.delivery ? 'عميل دليفري' : 'عميل مباشر');
    final customerPhone = order.customer.phone.trim();

    final firstThree =
        order.items.take(3).map((CartItemModel item) => item.name).join('، ');
    final extraCount = order.items.length - 3;
    final itemsSummary =
        extraCount > 0 ? '$firstThree (+$extraCount)' : firstThree;

    return M3Card(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '#$cleanInv',
                        style: AppTextStyles.num(
                          size: 16,
                          weight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        order.orderType.label,
                        style: AppTextStyles.ar(
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    Text(
                      dtStr,
                      style: AppTextStyles.num(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${AppFormatters.formatMoney(order.total)} ج.م',
                style: AppTextStyles.num(
                  size: 16,
                  weight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          if (showCustomerRow) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Icon(
                  Symbols.person_rounded,
                  size: 17,
                  color: AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    customerName,
                    style: AppTextStyles.ar(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (customerPhone.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 6),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '($customerPhone)',
                      style: AppTextStyles.num(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  itemsSummary.isEmpty ? 'بدون أصناف' : itemsSummary,
                  style: AppTextStyles.ar(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppFormatters.formatItemsCount(order.items.length),
                style: AppTextStyles.num(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
