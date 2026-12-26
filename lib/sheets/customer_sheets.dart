import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../widgets/common_ui.dart';

Future<void> showCustomerPickerSheet(BuildContext context) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => const _CustomerPickerSheet(),
  );
}

Future<void> showContactDetailSheet(
  BuildContext context, {
  required CustomerModel customer,
}) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => _ContactDetailSheet(customer: customer),
  );
}

Future<bool?> showCustomerFormSheet(
  BuildContext context, {
  CustomerModel? editingCustomer,
  bool linkToOrder = false,
}) {
  return showM3ModalSheet<bool>(
    context: context,
    builder: (BuildContext _) => _CustomerFormSheet(
      editingCustomer: editingCustomer,
      linkToOrder: linkToOrder,
    ),
  );
}

class _CustomerPickerSheet extends StatelessWidget {
  const _CustomerPickerSheet();

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final customers = pos.sortedCustomers;

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'اختيار عميل التوصيل',
                style: AppTextStyles.ar(
                  size: 19,
                  weight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              M3PillButton.tonal(
                label: 'عميل جديد',
                icon: Symbols.person_add_rounded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                fontSize: 12.5,
                iconSize: 17,
                onPressed: () async {
                  final created = await showCustomerFormSheet(
                    context,
                    linkToOrder: true,
                  );
                  if (created == true && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (customers.isEmpty)
            const M3EmptyState(
              icon: Symbols.contacts_rounded,
              title: 'لا يوجد عملاء مسجلون بعد',
            )
          else
            Column(
              children: <Widget>[
                for (int i = 0; i < customers.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 8),
                  _PickerCustomerRow(
                    customer: customers[i],
                    selected: customers[i].id == pos.selectedCustomerId,
                    onTap: () {
                      pos.selectCustomerForOrder(
                        customers[i].id,
                        switchToDelivery: true,
                      );
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _PickerCustomerRow extends StatelessWidget {
  const _PickerCustomerRow({
    required this.customer,
    required this.selected,
    required this.onTap,
  });

  final CustomerModel customer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phone = customer.phone.trim();
    return M3Card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: selected
          ? Border.all(color: AppColors.primary, width: 2)
          : null,
      onTap: onTap,
      child: Row(
        children: <Widget>[
          CustomerAvatar(
            name: customer.name,
            size: 40,
            fontSize: 15,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  customer.name,
                  style: AppTextStyles.ar(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (phone.isNotEmpty)
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      phone,
                      style: AppTextStyles.num(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (selected)
            const Icon(
              Symbols.check_circle_rounded,
              size: 22,
              fill: 1,
              color: AppColors.primary,
            ),
        ],
      ),
    );
  }
}

class _ContactDetailSheet extends StatelessWidget {
  const _ContactDetailSheet({
    required this.customer,
  });

  final CustomerModel customer;

  Future<void> _callCustomer(BuildContext context, String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty) {
      AppSnackbar.show(
        context,
        'لا يوجد رقم هاتف مسجل لهذا العميل',
        icon: Symbols.info_rounded,
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: clean);
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        AppSnackbar.show(
          context,
          'تعذر فتح تطبيق الاتصال',
          icon: Symbols.warning_rounded,
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.show(
          context,
          'تعذر فتح تطبيق الاتصال',
          icon: Symbols.warning_rounded,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.read<PosProvider>();
    final phone = customer.phone.trim();
    final address = customer.address.trim();
    final notes = customer.notes.trim();

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 6),
          Center(
            child: CustomerAvatar(
              name: customer.name,
              size: 80,
              fontSize: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            customer.name,
            textAlign: TextAlign.center,
            style: AppTextStyles.ar(
              size: 22,
              weight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: phone.isNotEmpty
                ? Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      phone,
                      style: AppTextStyles.num(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  )
                : Text(
                    'بدون رقم',
                    style: AppTextStyles.ar(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: _ContactQuickAction(
                  label: 'اختيار للطلب',
                  icon: Symbols.shopping_bag_rounded,
                  background: AppColors.primary,
                  foreground: AppColors.onPrimary,
                  onTap: () {
                    pos.selectCustomerForOrder(
                      customer.id,
                      switchToDelivery: true,
                    );
                    Navigator.of(context).pop();
                    AppSnackbar.show(context, 'تم اختيار العميل لطلب الدليفري');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ContactQuickAction(
                  label: 'اتصال',
                  icon: Symbols.call_rounded,
                  background: AppColors.primaryContainer,
                  foreground: AppColors.onPrimaryContainer,
                  onTap: () => _callCustomer(context, phone),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ContactQuickAction(
                  label: 'تعديل',
                  icon: Symbols.edit_rounded,
                  background: Colors.transparent,
                  foreground: AppColors.onSurface,
                  borderSide: const BorderSide(
                    color: AppColors.outlineVariant,
                    width: 1,
                  ),
                  onTap: () {
                    final nav = Navigator.of(context);
                    final hostContext = nav.overlay?.context ?? context;
                    nav.pop();
                    showCustomerFormSheet(
                      hostContext,
                      editingCustomer: customer,
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          M3Card(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Symbols.location_on_rounded,
                        size: 20,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'العنوان بالتفصيل',
                            style: AppTextStyles.ar(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            address.isEmpty ? 'لم يتم إدخال عنوان' : address,
                            style: AppTextStyles.ar(
                              size: 14,
                              weight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (notes.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  const M3ListDivider(),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Symbols.sticky_note_2_rounded,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'ملاحظات للمندوب',
                              style: AppTextStyles.ar(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              notes,
                              style: AppTextStyles.ar(
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          M3PillButton.error(
            label: 'حذف جهة الاتصال',
            icon: Symbols.delete_rounded,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            fontSize: 14,
            expanded: true,
            onPressed: () {
              pos.deleteCustomer(customer.id);
              Navigator.of(context).pop();
              AppSnackbar.show(
                context,
                'تم حذف جهة الاتصال',
                icon: Symbols.delete_rounded,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ContactQuickAction extends StatelessWidget {
  const _ContactQuickAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderSide,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final BorderSide? borderSide;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: borderSide ?? BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 22, color: foreground),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.ar(
                  size: 12,
                  weight: FontWeight.w700,
                  color: foreground,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerFormSheet extends StatefulWidget {
  const _CustomerFormSheet({
    this.editingCustomer,
    required this.linkToOrder,
  });

  final CustomerModel? editingCustomer;
  final bool linkToOrder;

  @override
  State<_CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<_CustomerFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final c = widget.editingCustomer;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _notesController = TextEditingController(text: c?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      AppSnackbar.show(
        context,
        'يرجى إدخال اسم العميل',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    final pos = context.read<PosProvider>();
    final existing = widget.editingCustomer;

    if (existing != null) {
      pos.updateCustomer(
        existing.copyWith(
          name: name,
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          notes: _notesController.text.trim(),
        ),
      );
      Navigator.of(context).pop(true);
      AppSnackbar.show(context, 'تم تحديث بيانات العميل');
    } else {
      pos.addCustomer(
        name: name,
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        notes: _notesController.text.trim(),
        selectForCurrentOrder: widget.linkToOrder,
      );
      Navigator.of(context).pop(true);
      AppSnackbar.show(context, 'تمت إضافة العميل بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editingCustomer != null;

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            isEditing ? 'تعديل بيانات العميل' : 'إضافة عميل جديد',
            style: AppTextStyles.ar(
              size: 20,
              weight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          const M3FieldLabel(text: 'اسم العميل'),
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'أدخل اسم العميل',
            ),
          ),
          const SizedBox(height: 12),
          const M3FieldLabel(text: 'رقم الهاتف'),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.num(size: 15, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: '01xxxxxxxxx',
            ),
          ),
          const SizedBox(height: 12),
          const M3FieldLabel(text: 'العنوان بالتفصيل'),
          TextField(
            controller: _addressController,
            maxLines: 2,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'الشارع، رقم العمارة، الدور، الشقة...',
            ),
          ),
          const SizedBox(height: 12),
          const M3FieldLabel(text: 'ملاحظات للمندوب (اختياري)'),
          TextField(
            controller: _notesController,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'ملاحظات إضافية للتوصيل',
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 20),
          M3PillButton.primary(
            label: 'حفظ بيانات العميل',
            icon: Symbols.check_rounded,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            fontSize: 15,
            expanded: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
