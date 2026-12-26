import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../widgets/common_ui.dart';

Future<void> showAddCartItemSheet(
  BuildContext context, {
  required ProductModel product,
  CartItemModel? editingItem,
}) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => _AddCartItemSheet(
      product: product,
      editingItem: editingItem,
    ),
  );
}

class _AddCartItemSheet extends StatefulWidget {
  const _AddCartItemSheet({
    required this.product,
    this.editingItem,
  });

  final ProductModel product;
  final CartItemModel? editingItem;

  @override
  State<_AddCartItemSheet> createState() => _AddCartItemSheetState();
}

class _AddCartItemSheetState extends State<_AddCartItemSheet> {
  late final TextEditingController _inputController;
  late String _mode; // 'weight' | 'amount' | 'piece'

  @override
  void initState() {
    super.initState();
    final isPiece = widget.product.isPiece;
    final existing = widget.editingItem;

    if (isPiece) {
      _mode = 'piece';
      final initialQty = existing != null ? existing.quantity : 1;
      _inputController = TextEditingController(text: '$initialQty');
    } else {
      _mode = (existing != null && existing.mode == 'amount')
          ? 'amount'
          : 'weight';
      if (existing != null) {
        final raw = _mode == 'weight'
            ? '${existing.weightGrams}'
            : AppFormatters.formatMoney(existing.totalPrice);
        _inputController = TextEditingController(text: raw);
      } else {
        _inputController = TextEditingController(text: '250');
      }
    }
    _inputController.addListener(_onValueChanged);
  }

  void _onValueChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _inputController
      ..removeListener(_onValueChanged)
      ..dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      final defaultText = mode == 'weight' ? '250' : '50';
      _inputController.value = TextEditingValue(
        text: defaultText,
        selection: TextSelection.collapsed(offset: defaultText.length),
      );
    });
  }

  void _setQuickValue(String text) {
    _inputController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _stepPiece(int delta) {
    final current = int.tryParse(_inputController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 9999);
    _setQuickValue('$next');
  }

  double get _numericValue =>
      double.tryParse(_inputController.text.trim()) ?? 0.0;

  void _submit() {
    final val = _numericValue;
    if (val <= 0) {
      AppSnackbar.show(
        context,
        'يرجى إدخال قيمة صحيحة أكبر من صفر',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    final pos = context.read<PosProvider>();
    final prod = widget.product;
    final unitPrice = prod.pricePerUnit;
    final existing = widget.editingItem;

    int quantity = 1;
    int weightGrams = 0;
    double totalPrice = 0;

    if (prod.isPiece) {
      quantity = val.round().clamp(1, 9999);
      totalPrice = double.parse((quantity * unitPrice).toStringAsFixed(2));
    } else if (_mode == 'weight') {
      weightGrams = val.round();
      totalPrice =
          double.parse(((weightGrams / 1000.0) * unitPrice).toStringAsFixed(2));
    } else {
      totalPrice = double.parse(val.toStringAsFixed(2));
      weightGrams =
          unitPrice > 0 ? ((totalPrice / unitPrice) * 1000).round() : 0;
    }

    final item = CartItemModel(
      id: existing?.id ?? 'ci-${DateTime.now().microsecondsSinceEpoch}',
      productId: prod.id,
      name: prod.name,
      pricePerUnit: unitPrice,
      unitType: prod.unitType,
      quantity: quantity,
      weightGrams: weightGrams,
      totalPrice: totalPrice,
      mode: _mode,
    );

    if (existing != null) {
      pos.updateCartItem(existing.id, item);
      Navigator.of(context).pop();
      AppSnackbar.show(context, 'تم تحديث الصنف في السلة');
    } else {
      pos.addCartItem(item);
      Navigator.of(context).pop();
      AppSnackbar.show(context, 'تمت إضافة ${prod.name} للسلة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prod = widget.product;
    final isPiece = prod.isPiece;
    final isEditing = widget.editingItem != null;
    final val = _numericValue;

    final String inputLabel;
    final String calcLabel;
    final String calcValue;

    if (isPiece) {
      final qty = val < 0 ? 0 : val.round();
      inputLabel = 'أدخل العدد (قطعة)';
      calcLabel = 'الإجمالي:';
      calcValue = '${AppFormatters.formatMoney(qty * prod.pricePerUnit)} ج.م';
    } else if (_mode == 'weight') {
      inputLabel = 'أدخل الوزن بالجرام';
      calcLabel = 'السعر المحسوب:';
      final price = (val / 1000.0) * prod.pricePerUnit;
      calcValue = '${AppFormatters.formatMoney(price)} ج.م';
    } else {
      inputLabel = 'أدخل المبلغ بالجنيه (ج.م)';
      calcLabel = 'الوزن المحسوب:';
      final grams = prod.pricePerUnit > 0
          ? ((val / prod.pricePerUnit) * 1000).round()
          : 0;
      calcValue = AppFormatters.formatWeight(grams);
    }

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      prod.name,
                      style: AppTextStyles.ar(
                        size: 20,
                        weight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          isPiece ? 'سعر القطعة: ' : 'سعر الكيلو: ',
                          style: AppTextStyles.ar(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${AppFormatters.formatMoney(prod.pricePerUnit)} ج.م',
                          style: AppTextStyles.num(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              M3CloseCircleButton(
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!isPiece) ...<Widget>[
            M3SegmentedButton<String>(
              selected: _mode,
              onChanged: _switchMode,
              items: const <M3SegmentItem<String>>[
                M3SegmentItem<String>(
                  value: 'weight',
                  label: 'بالوزن (جرام)',
                  icon: Symbols.scale_rounded,
                ),
                M3SegmentItem<String>(
                  value: 'amount',
                  label: 'بالمبلغ (ج.م)',
                  icon: Symbols.payments_rounded,
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainerSolid,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  inputLabel,
                  style: AppTextStyles.ar(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.onSecondaryContainer
                        .withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (isPiece)
                      _StepCircleButton(
                        icon: Symbols.remove_rounded,
                        onTap: () => _stepPiece(-1),
                      ),
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        textAlign: TextAlign.center,
                        keyboardType: isPiece
                            ? TextInputType.number
                            : const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                        inputFormatters: <TextInputFormatter>[
                          isPiece
                              ? FilteringTextInputFormatter.digitsOnly
                              : FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                        ],
                        style: AppTextStyles.num(
                          size: 42,
                          weight: FontWeight.w800,
                          color: AppColors.onSecondaryContainer,
                          height: 1.1,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          hintText: '0',
                          hintStyle: AppTextStyles.num(
                            size: 42,
                            weight: FontWeight.w800,
                            color: AppColors.onSecondaryContainer
                                .withValues(alpha: 0.35),
                            height: 1.1,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ),
                    ),
                    if (isPiece)
                      _StepCircleButton(
                        icon: Symbols.add_rounded,
                        onTap: () => _stepPiece(1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(
                  height: 1,
                  color: AppColors.outlineVariant.withValues(alpha: 0.65),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      calcLabel,
                      style: AppTextStyles.ar(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      calcValue,
                      style: AppTextStyles.num(
                        size: 18,
                        weight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: _buildQuickChips(isPiece),
          ),
          const SizedBox(height: 18),
          M3PillButton.primary(
            label: isEditing ? 'تحديث الصنف' : 'إضافة إلى السلة',
            icon: isEditing
                ? Symbols.check_rounded
                : Symbols.add_shopping_cart_rounded,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            fontSize: 15.5,
            expanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildQuickChips(bool isPiece) {
    if (isPiece) {
      const values = <int>[1, 2, 3, 5, 10];
      return values
          .map(
            (int n) => M3FilterChip(
              label: '$n',
              isNumeric: true,
              selected: _inputController.text.trim() == '$n',
              onTap: () => _setQuickValue('$n'),
            ),
          )
          .toList();
    }

    if (_mode == 'weight') {
      const presets = <({String label, String val})>[
        (label: '125 جم', val: '125'),
        (label: '250 جم', val: '250'),
        (label: '500 جم', val: '500'),
        (label: '1 كجم', val: '1000'),
      ];
      return presets
          .map(
            (({String label, String val}) p) => M3FilterChip(
              label: p.label,
              isNumeric: true,
              selected: _inputController.text.trim() == p.val,
              onTap: () => _setQuickValue(p.val),
            ),
          )
          .toList();
    }

    const amounts = <({String label, String val})>[
      (label: '10 ج.م', val: '10'),
      (label: '20 ج.م', val: '20'),
      (label: '50 ج.م', val: '50'),
      (label: '100 ج.م', val: '100'),
    ];
    return amounts
        .map(
          (({String label, String val}) p) => M3FilterChip(
            label: p.label,
            isNumeric: true,
            selected: _inputController.text.trim() == p.val,
            onTap: () => _setQuickValue(p.val),
          ),
        )
        .toList();
  }
}

class _StepCircleButton extends StatelessWidget {
  const _StepCircleButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 22,
            color: AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}
