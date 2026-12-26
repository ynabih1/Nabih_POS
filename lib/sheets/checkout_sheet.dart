import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../widgets/common_ui.dart';
import 'add_cart_item_sheet.dart';
import 'customer_sheets.dart';

Future<void> showCheckoutSheet(BuildContext context) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => const _CheckoutSheet(),
  );
}

class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet();

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  late final TextEditingController _feeController;
  final TextEditingController _paidController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final initialFee = context.read<PosProvider>().deliveryFee;
    _feeController = TextEditingController(
      text: initialFee == 0
          ? '0'
          : (initialFee == initialFee.roundToDouble()
              ? '${initialFee.round()}'
              : AppFormatters.formatMoney(initialFee)),
    );
    _paidController.addListener(_onPaidChanged);
  }

  void _onPaidChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _feeController.dispose();
    _paidController
      ..removeListener(_onPaidChanged)
      ..dispose();
    super.dispose();
  }

  void _setQuickFee(PosProvider pos, double fee) {
    final text = fee == fee.roundToDouble()
        ? '${fee.round()}'
        : AppFormatters.formatMoney(fee);
    _feeController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    pos.setDeliveryFee(fee);
  }

  void _onFeeTyped(PosProvider pos, String value) {
    final parsed = double.tryParse(value.trim()) ?? 0.0;
    pos.setDeliveryFee(parsed < 0 ? 0.0 : parsed);
  }

  ProductModel _resolveProductForEdit(PosProvider pos, CartItemModel item) {
    for (final p in pos.products) {
      if (p.id == item.productId) return p;
    }
    return ProductModel(
      id: item.productId,
      name: item.name,
      pricePerUnit: item.pricePerUnit,
      unitType: item.unitType,
      categoryId: '',
    );
  }

  Future<void> _completeOrder(bool shouldPrint) async {
    if (_isSubmitting) return;
    final pos = context.read<PosProvider>();
    if (pos.cart.isEmpty) return;

    setState(() => _isSubmitting = true);

    final paidVal = double.tryParse(_paidController.text.trim());
    final navigator = Navigator.of(context);
    final hostContext = navigator.overlay?.context ?? context;

    final order = pos.completeOrder(
      paidAmount: (paidVal != null && paidVal > 0) ? paidVal : null,
    );
    final cleanInv = AppFormatters.cleanInvoiceNumber(order.invoiceNumber);

    navigator.pop();

    if (!shouldPrint) {
      if (hostContext.mounted) {
        AppSnackbar.show(
          hostContext,
          'تم حفظ الفاتورة #$cleanInv بنجاح',
          icon: Symbols.check_circle_rounded,
        );
      }
      return;
    }

    if (!pos.isPrinterConnected) {
      if (hostContext.mounted) {
        AppSnackbar.show(
          hostContext,
          'تم حفظ الفاتورة #$cleanInv (الطابعة غير متصلة)',
          icon: Symbols.check_circle_rounded,
        );
      }
      return;
    }

    final result = await pos.printOrder(order);
    if (hostContext.mounted) {
      AppSnackbar.show(
        hostContext,
        result.success
            ? 'تم حفظ وطباعة الفاتورة #$cleanInv'
            : 'تم الحفظ #$cleanInv • ${result.message}',
        icon: result.success ? Symbols.print_rounded : Symbols.warning_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final isDirect = pos.currentOrderType == OrderType.direct;
    final subtotal = pos.cartSubtotal;
    final effectiveFee = pos.effectiveDeliveryFee;
    final total = pos.cartTotal;

    final paidVal = double.tryParse(_paidController.text.trim());
    final hasPaid = paidVal != null && paidVal > 0;
    final change =
        hasPaid ? (paidVal - total > 0 ? paidVal - total : 0.0) : 0.0;

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'إتمام الطلب',
                style: AppTextStyles.ar(
                  size: 20,
                  weight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              M3PillButton.error(
                label: 'إفراغ السلة',
                icon: Symbols.delete_sweep_rounded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                fontSize: 12,
                iconSize: 16,
                onPressed: () {
                  pos.clearCart();
                  Navigator.of(context).pop();
                  AppSnackbar.show(
                    context,
                    'تم إفراغ السلة',
                    icon: Symbols.delete_sweep_rounded,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          M3SegmentedButton<OrderType>(
            selected: pos.currentOrderType,
            onChanged: pos.setOrderType,
            items: const <M3SegmentItem<OrderType>>[
              M3SegmentItem<OrderType>(
                value: OrderType.direct,
                label: 'بيع مباشر',
                icon: Symbols.storefront_rounded,
              ),
              M3SegmentItem<OrderType>(
                value: OrderType.delivery,
                label: 'دليفري',
                icon: Symbols.delivery_dining_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const M3FieldLabel(text: 'الأصناف المطلوبة (اضغط على الصنف للتعديل)'),
          M3Card(
            child: Column(
              children: <Widget>[
                for (int i = 0; i < pos.cart.length; i++) ...<Widget>[
                  if (i > 0) const M3ListDivider(),
                  _CartReviewRow(
                    item: pos.cart[i],
                    onEdit: () => showAddCartItemSheet(
                      context,
                      product: _resolveProductForEdit(pos, pos.cart[i]),
                      editingItem: pos.cart[i],
                    ),
                    onRemove: () {
                      pos.removeCartItem(pos.cart[i].id);
                      if (pos.cart.isEmpty) {
                        Navigator.of(context).pop();
                        AppSnackbar.show(
                          context,
                          'السلة فارغة الآن',
                          icon: Symbols.shopping_cart_rounded,
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          if (!isDirect) ...<Widget>[
            const SizedBox(height: 18),
            const M3FieldLabel(text: 'عميل التوصيل'),
            _DeliveryCustomerCard(
              customer: pos.selectedCustomer,
              onTap: () => showCustomerPickerSheet(context),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'رسوم التوصيل (ج.م)',
                  style: AppTextStyles.ar(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                SizedBox(
                  width: 112,
                  child: TextField(
                    controller: _feeController,
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    style: AppTextStyles.num(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '0',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onChanged: (String v) => _onFeeTyped(pos, v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                M3FilterChip(
                  label: 'مجاني',
                  selected: pos.deliveryFee == 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  fontSize: 12,
                  onTap: () => _setQuickFee(pos, 0),
                ),
                for (final fee in const <double>[15, 20, 25, 30])
                  M3FilterChip(
                    label: '${fee.round()} ج.م',
                    isNumeric: true,
                    selected: pos.deliveryFee == fee,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    fontSize: 12,
                    onTap: () => _setQuickFee(pos, fee),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          M3Card(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'المجموع الفرعي',
                      style: AppTextStyles.ar(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${AppFormatters.formatMoney(subtotal)} ج.م',
                      style: AppTextStyles.num(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                if (!isDirect) ...<Widget>[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'رسوم التوصيل',
                        style: AppTextStyles.ar(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        effectiveFee == 0
                            ? 'مجاني'
                            : '${AppFormatters.formatMoney(effectiveFee)} ج.م',
                        style: AppTextStyles.num(
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Divider(
                  height: 1,
                  color: AppColors.outlineVariant.withValues(alpha: 0.55),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'الإجمالي النهائي',
                      style: AppTextStyles.ar(
                        size: 17,
                        weight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${AppFormatters.formatMoney(total)} ج.م',
                      style: AppTextStyles.num(
                        size: 19,
                        weight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'المدفوع (اختياري)',
                            style: AppTextStyles.ar(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _paidController,
                            textAlign: TextAlign.center,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            style: AppTextStyles.num(
                              size: 16,
                              weight: FontWeight.w800,
                              color: AppColors.onSurface,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              hintText: '0',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                AppColors.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              'الباقي للعميل',
                              style: AppTextStyles.ar(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${AppFormatters.formatMoney(change)} ج.م',
                              style: AppTextStyles.num(
                                size: 16,
                                weight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                flex: 2,
                child: M3PillButton.primary(
                  label: 'حفظ وطباعة الفاتورة',
                  icon: Symbols.print_rounded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 14,
                  ),
                  fontSize: 14.5,
                  expanded: true,
                  onPressed:
                      _isSubmitting ? null : () => _completeOrder(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: M3PillButton.tonal(
                  label: 'حفظ فقط',
                  icon: Symbols.check_circle_rounded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 10,
                  ),
                  fontSize: 13.5,
                  expanded: true,
                  onPressed:
                      _isSubmitting ? null : () => _completeOrder(false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartReviewRow extends StatelessWidget {
  const _CartReviewRow({
    required this.item,
    required this.onEdit,
    required this.onRemove,
  });

  final CartItemModel item;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.name,
                    style: AppTextStyles.ar(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.formattedQuantity} × ${AppFormatters.formatMoney(item.pricePerUnit)} ج.م',
                    style: AppTextStyles.num(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${AppFormatters.formatMoney(item.totalPrice)} ج.م',
            style: AppTextStyles.num(
              size: 14,
              weight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.errorContainer,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onRemove,
              child: const SizedBox(
                width: 32,
                height: 32,
                child: Icon(
                  Symbols.close_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryCustomerCard extends StatelessWidget {
  const _DeliveryCustomerCard({
    required this.customer,
    required this.onTap,
  });

  final CustomerModel? customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    if (c == null) {
      return M3Card(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Symbols.person_search_rounded,
                size: 22,
                color: AppColors.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'اختيار عميل من دفتر العملاء',
                    style: AppTextStyles.ar(
                      size: 14,
                      weight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    'اضغط لاختيار عميل أو إضافة عميل جديد',
                    style: AppTextStyles.ar(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Symbols.chevron_left_rounded,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      );
    }

    return M3Card(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          CustomerAvatar(
            name: c.name,
            size: 44,
            fontSize: 17,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  c.name,
                  style: AppTextStyles.ar(
                    size: 14,
                    weight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (c.phone.trim().isNotEmpty)
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      c.phone.trim(),
                      style: AppTextStyles.num(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (c.address.trim().isNotEmpty)
                  Text(
                    c.address.trim(),
                    style: AppTextStyles.ar(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'تغيير',
                style: AppTextStyles.ar(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const Icon(
                Symbols.chevron_left_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
