import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../widgets/common_ui.dart';

Future<void> showProductFormSheet(
  BuildContext context, {
  ProductModel? editingProduct,
}) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => _ProductFormSheet(
      editingProduct: editingProduct,
    ),
  );
}

Future<void> showManageCategoriesSheet(BuildContext context) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => const _ManageCategoriesSheet(),
  );
}

class _ProductFormSheet extends StatefulWidget {
  const _ProductFormSheet({
    this.editingProduct,
  });

  final ProductModel? editingProduct;

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late UnitType _unitType;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    final prod = widget.editingProduct;
    _nameController = TextEditingController(text: prod?.name ?? '');
    _priceController = TextEditingController(
      text: prod != null ? prod.pricePerUnit.toString() : '',
    );
    _unitType = prod?.unitType ?? UnitType.weight;

    final categories = context.read<PosProvider>().categories;
    if (prod != null &&
        categories.any((CategoryModel c) => c.id == prod.categoryId)) {
      _selectedCategoryId = prod.categoryId;
    } else if (categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save(List<CategoryModel> categories) {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final catId = (_selectedCategoryId != null &&
            categories.any((CategoryModel c) => c.id == _selectedCategoryId))
        ? _selectedCategoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    if (categories.isEmpty || catId == null) {
      AppSnackbar.show(
        context,
        'يرجى إضافة قسم أولاً من إدارة الأقسام',
        icon: Symbols.warning_rounded,
      );
      return;
    }
    if (name.isEmpty || price == null || price <= 0) {
      AppSnackbar.show(
        context,
        'يرجى إدخال اسم الصنف وسعر صحيح',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    final pos = context.read<PosProvider>();
    final existing = widget.editingProduct;

    if (existing != null) {
      pos.updateProduct(
        existing.copyWith(
          name: name,
          pricePerUnit: price,
          unitType: _unitType,
          categoryId: catId,
        ),
      );
      Navigator.of(context).pop();
      AppSnackbar.show(context, 'تم تعديل الصنف بنجاح');
    } else {
      pos.addProduct(
        name: name,
        pricePerUnit: price,
        unitType: _unitType,
        categoryId: catId,
      );
      Navigator.of(context).pop();
      AppSnackbar.show(context, 'تمت إضافة الصنف بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final categories = pos.categories;
    final isEditing = widget.editingProduct != null;

    final String? effectiveCatId = (_selectedCategoryId != null &&
            categories.any((CategoryModel c) => c.id == _selectedCategoryId))
        ? _selectedCategoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            isEditing ? 'تعديل الصنف' : 'إضافة صنف جديد',
            style: AppTextStyles.ar(
              size: 20,
              weight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          const M3FieldLabel(text: 'اسم الصنف'),
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'أدخل اسم الصنف',
            ),
          ),
          const SizedBox(height: 14),
          const M3FieldLabel(text: 'وحدة البيع'),
          M3SegmentedButton<UnitType>(
            selected: _unitType,
            onChanged: (UnitType u) => setState(() => _unitType = u),
            items: const <M3SegmentItem<UnitType>>[
              M3SegmentItem<UnitType>(
                value: UnitType.weight,
                label: 'بالوزن (كجم)',
                icon: Symbols.scale_rounded,
              ),
              M3SegmentItem<UnitType>(
                value: UnitType.piece,
                label: 'بالقطعة',
                icon: Symbols.inventory_2_rounded,
              ),
            ],
          ),
          const SizedBox(height: 14),
          M3FieldLabel(
            text: _unitType == UnitType.piece
                ? 'سعر القطعة (ج.م)'
                : 'السعر للكيلو (ج.م)',
          ),
          TextField(
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            style: AppTextStyles.num(size: 18, weight: FontWeight.w800),
            decoration: const InputDecoration(
              hintText: '0.00',
            ),
          ),
          const SizedBox(height: 14),
          const M3FieldLabel(text: 'القسم'),
          if (categories.isEmpty)
            M3Card(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Symbols.info_rounded,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'لا توجد أقسام بعد، أضف قسماً أولاً',
                      style: AppTextStyles.ar(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  M3PillButton.tonal(
                    label: 'إدارة الأقسام',
                    icon: Symbols.category_rounded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    fontSize: 12,
                    iconSize: 16,
                    onPressed: () => showManageCategoriesSheet(context),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<String>(
              key: ValueKey<String?>(effectiveCatId),
              initialValue: effectiveCatId,
              isExpanded: true,
              decoration: const InputDecoration(),
              items: categories
                  .map(
                    (CategoryModel c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(
                        c.name,
                        style: AppTextStyles.ar(
                          size: 14.5,
                          weight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (String? val) {
                setState(() => _selectedCategoryId = val);
              },
            ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              if (isEditing) ...<Widget>[
                Material(
                  color: AppColors.errorContainer,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      pos.deleteProduct(widget.editingProduct!.id);
                      Navigator.of(context).pop();
                      AppSnackbar.show(
                        context,
                        'تم حذف الصنف',
                        icon: Symbols.delete_rounded,
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Icon(
                        Symbols.delete_rounded,
                        size: 20,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: M3PillButton.primary(
                  label: 'حفظ الصنف',
                  icon: Symbols.save_rounded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 20,
                  ),
                  fontSize: 15,
                  expanded: true,
                  onPressed: () => _save(categories),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ManageCategoriesSheet extends StatefulWidget {
  const _ManageCategoriesSheet();

  @override
  State<_ManageCategoriesSheet> createState() => _ManageCategoriesSheetState();
}

class _ManageCategoriesSheetState extends State<_ManageCategoriesSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _editingCategoryId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      AppSnackbar.show(
        context,
        'يرجى إدخال اسم القسم',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    final pos = context.read<PosProvider>();
    if (_editingCategoryId != null) {
      pos.updateCategory(_editingCategoryId!, name);
      setState(() {
        _editingCategoryId = null;
        _controller.clear();
      });
      AppSnackbar.show(context, 'تم تحديث اسم القسم');
    } else {
      pos.addCategory(name);
      _controller.clear();
      AppSnackbar.show(context, 'تمت إضافة القسم');
    }
  }

  void _startEdit(CategoryModel cat) {
    setState(() {
      _editingCategoryId = cat.id;
      _controller.value = TextEditingValue(
        text: cat.name,
        selection: TextSelection.collapsed(offset: cat.name.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final categories = pos.categories;

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'إدارة الأقسام',
            style: AppTextStyles.ar(
              size: 20,
              weight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.done,
                  style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: 'اسم القسم الجديد...',
                  ),
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(width: 8),
              M3PillButton.primary(
                label: _editingCategoryId != null ? 'تحديث' : 'إضافة',
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                fontSize: 14,
                onPressed: _save,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (categories.isEmpty)
            const M3EmptyState(
              icon: Symbols.category_rounded,
              title: 'لا توجد أقسام مضافة بعد',
            )
          else
            M3Card(
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < categories.length; i++) ...<Widget>[
                    if (i > 0) const M3ListDivider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              categories[i].name,
                              style: AppTextStyles.ar(
                                size: 14.5,
                                weight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          Material(
                            color: AppColors.surface,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _startEdit(categories[i]),
                              child: const SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Symbols.edit_rounded,
                                  size: 18,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: AppColors.errorContainer,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                final deletedId = categories[i].id;
                                pos.deleteCategory(deletedId);
                                if (_editingCategoryId == deletedId) {
                                  setState(() {
                                    _editingCategoryId = null;
                                    _controller.clear();
                                  });
                                }
                                AppSnackbar.show(
                                  context,
                                  'تم حذف القسم وأصنافه',
                                  icon: Symbols.delete_rounded,
                                );
                              },
                              child: const SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Symbols.delete_rounded,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
