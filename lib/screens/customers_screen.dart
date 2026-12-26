import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../sheets/customer_sheets.dart';
import '../widgets/chrome_widgets.dart';
import '../widgets/common_ui.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final grouped = pos.groupedCustomers;
    final bottomPad = MediaQuery.of(context).padding.bottom + 170.0;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverGlassAppBar(
          title: 'العملاء',
          trailing: M3PillButton.primary(
            label: 'عميل جديد',
            icon: Symbols.person_add_rounded,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            fontSize: 12.5,
            iconSize: 17,
            onPressed: () => showCustomerFormSheet(context),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
                child: grouped.isEmpty
                    ? const M3EmptyState(
                        icon: Symbols.contacts_rounded,
                        title: 'لا يوجد عملاء مسجلون بعد',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: grouped.entries.map((
                          MapEntry<String, List<CustomerModel>> entry,
                        ) {
                          final items = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                                  child: Text(
                                    entry.key,
                                    style: AppTextStyles.ar(
                                      size: 12.5,
                                      weight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                M3Card(
                                  child: Column(
                                    children: <Widget>[
                                      for (int i = 0;
                                          i < items.length;
                                          i++) ...<Widget>[
                                        if (i > 0) const M3ListDivider(),
                                        _CustomerContactRow(
                                          customer: items[i],
                                          isSelected: items[i].id ==
                                              pos.selectedCustomerId,
                                          onTap: () => showContactDetailSheet(
                                            context,
                                            customer: items[i],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomerContactRow extends StatelessWidget {
  const _CustomerContactRow({
    required this.customer,
    required this.isSelected,
    required this.onTap,
  });

  final CustomerModel customer;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phoneText =
        customer.phone.trim().isEmpty ? 'بدون رقم' : customer.phone.trim();
    final hasPhone = customer.phone.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            CustomerAvatar(
              name: customer.name,
              size: 44,
              fontSize: 17,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          customer.name,
                          style: AppTextStyles.ar(
                            size: 15,
                            weight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isSelected) ...<Widget>[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            'للطلب الحالي',
                            style: AppTextStyles.ar(
                              size: 10,
                              weight: FontWeight.w800,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  hasPhone
                      ? Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            phoneText,
                            style: AppTextStyles.num(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: AppColors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      : Text(
                          phoneText,
                          style: AppTextStyles.ar(
                            size: 12,
                            weight: FontWeight.w600,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Symbols.chevron_left_rounded,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
