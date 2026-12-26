import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../services/thermal_printer_service.dart';
import '../widgets/common_ui.dart';

Future<void> showPrinterSettingsSheet(BuildContext context) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => const _PrinterSettingsSheet(),
  );
}

Future<void> showShopSettingsSheet(BuildContext context) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => const _ShopSettingsSheet(),
  );
}

class _PrinterSettingsSheet extends StatefulWidget {
  const _PrinterSettingsSheet();

  @override
  State<_PrinterSettingsSheet> createState() => _PrinterSettingsSheetState();
}

class _PrinterSettingsSheetState extends State<_PrinterSettingsSheet> {
  bool _hasScanned = false;
  bool _isPrintingTest = false;

  Future<void> _handleScan() async {
    final pos = context.read<PosProvider>();
    setState(() => _hasScanned = true);
    final error = await pos.scanPrinters();
    if (!mounted) return;
    if (error != null) {
      AppSnackbar.show(context, error, icon: Symbols.warning_rounded);
    }
  }

  Future<void> _handleConnect(DiscoveredPrinter printer) async {
    final pos = context.read<PosProvider>();
    final result = await pos.connectPrinter(printer);
    if (!mounted) return;
    AppSnackbar.show(
      context,
      result.message,
      icon: result.success ? Symbols.print_rounded : Symbols.warning_rounded,
    );
  }

  Future<void> _handleDisconnect() async {
    final pos = context.read<PosProvider>();
    await pos.disconnectPrinter();
    if (!mounted) return;
    AppSnackbar.show(
      context,
      'تم قطع الاتصال بالطابعة',
      icon: Symbols.print_disabled_rounded,
    );
  }

  Future<void> _handleTestPrint() async {
    if (_isPrintingTest) return;
    final pos = context.read<PosProvider>();
    if (!pos.isPrinterConnected) {
      AppSnackbar.show(
        context,
        'يرجى الاتصال بالطابعة الحرارية أولاً',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    setState(() => _isPrintingTest = true);
    try {
      final result = await pos.printTestReceipt();
      if (!mounted) return;
      AppSnackbar.show(
        context,
        result.success
            ? 'تمت طباعة الفاتورة التجريبية بنجاح'
            : result.message,
        icon: result.success ? Symbols.print_rounded : Symbols.warning_rounded,
      );
    } finally {
      if (mounted) setState(() => _isPrintingTest = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final settings = pos.settings;
    final connected = pos.isPrinterConnected;
    final statusText = connected
        ? 'متصلة: ${pos.connectedPrinterName ?? 'الطابعة الحرارية'}'
        : 'غير متصلة';

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'إعدادات الطابعة الحرارية',
                style: AppTextStyles.ar(
                  size: 19,
                  weight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              M3CloseCircleButton(
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          M3Card(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Symbols.print_rounded,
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
                        'حالة الطابعة',
                        style: AppTextStyles.ar(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        statusText,
                        style: AppTextStyles.ar(
                          size: 13.5,
                          weight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (connected)
                  M3PillButton.primary(
                    label: 'قطع الاتصال',
                    icon: Symbols.link_off_rounded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    fontSize: 12,
                    iconSize: 17,
                    onPressed: _handleDisconnect,
                  )
                else
                  M3PillButton.primary(
                    label: pos.isScanningPrinters
                        ? 'جاري البحث...'
                        : 'البحث عن طابعة والاتصال',
                    icon: Symbols.search_rounded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    fontSize: 11.5,
                    iconSize: 16,
                    onPressed: pos.isScanningPrinters ? null : _handleScan,
                  ),
              ],
            ),
          ),
          if (!connected && (_hasScanned || pos.isScanningPrinters)) ...<Widget>[
            const SizedBox(height: 12),
            if (pos.isScanningPrinters)
              M3Card(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'جاري البحث عن الطابعات القريبة...',
                      style: AppTextStyles.ar(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else if (pos.discoveredPrinters.isEmpty)
              M3Card(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Text(
                  'لم يتم العثور على طابعات حرارية متاحة',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.ar(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              )
            else
              M3Card(
                child: Column(
                  children: <Widget>[
                    for (int i = 0;
                        i < pos.discoveredPrinters.length;
                        i++) ...<Widget>[
                      if (i > 0) const M3ListDivider(),
                      _DiscoveredPrinterRow(
                        printer: pos.discoveredPrinters[i],
                        isConnecting: pos.isConnectingPrinter,
                        onTap: () => _handleConnect(pos.discoveredPrinters[i]),
                      ),
                    ],
                  ],
                ),
              ),
          ],
          const SizedBox(height: 18),
          const M3FieldLabel(text: 'عرض الورق الحراري'),
          M3SegmentedButton<int>(
            selected: settings.paperWidth,
            onChanged: pos.updatePaperWidth,
            items: const <M3SegmentItem<int>>[
              M3SegmentItem<int>(
                value: 58,
                label: '58mm',
                isNumeric: true,
              ),
              M3SegmentItem<int>(
                value: 80,
                label: '80mm',
                isNumeric: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const M3FieldLabel(text: 'نمط الطباعة'),
          M3SegmentedButton<PrintMode>(
            selected: settings.printMode,
            onChanged: pos.updatePrintMode,
            items: const <M3SegmentItem<PrintMode>>[
              M3SegmentItem<PrintMode>(
                value: PrintMode.raster,
                label: 'رسم نقطي (Raster)',
              ),
              M3SegmentItem<PrintMode>(
                value: PrintMode.cp864,
                label: 'نص مباشر (CP864)',
                isNumeric: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'نمط الرسم النقطي يضمن دقة الخطوط العربية والباركود وتنسيق الأعمدة على جميع الطابعات الحرارية.',
            style: AppTextStyles.ar(
              size: 11.5,
              weight: FontWeight.w500,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          M3PillButton.tonal(
            label: _isPrintingTest
                ? 'جاري طباعة الفاتورة التجريبية...'
                : 'طباعة فاتورة تجريبية',
            icon: Symbols.receipt_long_rounded,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            fontSize: 14.5,
            expanded: true,
            onPressed: _isPrintingTest ? null : _handleTestPrint,
          ),
        ],
      ),
    );
  }
}

class _DiscoveredPrinterRow extends StatelessWidget {
  const _DiscoveredPrinterRow({
    required this.printer,
    required this.isConnecting,
    required this.onTap,
  });

  final DiscoveredPrinter printer;
  final bool isConnecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isConnecting ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            const Icon(
              Symbols.print_rounded,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    printer.name,
                    style: AppTextStyles.ar(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    printer.isBle ? 'اتصال لاسلكي سريع' : 'طابعة مقترنة',
                    style: AppTextStyles.ar(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (isConnecting)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(
                Symbols.chevron_left_rounded,
                size: 20,
                color: AppColors.primary,
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopSettingsSheet extends StatefulWidget {
  const _ShopSettingsSheet();

  @override
  State<_ShopSettingsSheet> createState() => _ShopSettingsSheetState();
}

class _ShopSettingsSheetState extends State<_ShopSettingsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _footerController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<PosProvider>().settings;
    _nameController = TextEditingController(text: settings.shopName);
    _phoneController = TextEditingController(text: settings.shopPhone);
    _footerController = TextEditingController(text: settings.footerText);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  void _save() {
    context.read<PosProvider>().updateShopSettings(
          shopName: _nameController.text.trim(),
          shopPhone: _phoneController.text.trim(),
          footerText: _footerController.text.trim(),
        );
    Navigator.of(context).pop();
    AppSnackbar.show(context, 'تم حفظ بيانات المحل بنجاح');
  }

  @override
  Widget build(BuildContext context) {
    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'بيانات المحل',
                style: AppTextStyles.ar(
                  size: 20,
                  weight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              M3CloseCircleButton(
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const M3FieldLabel(text: 'اسم المحل'),
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'أدخل اسم المحل',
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
              hintText: 'أدخل رقم الهاتف',
            ),
          ),
          const SizedBox(height: 12),
          const M3FieldLabel(text: 'رسالة التذييل'),
          TextField(
            controller: _footerController,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.ar(size: 14.5, weight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'أدخل رسالة تظهر أسفل الفاتورة',
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 20),
          M3PillButton.primary(
            label: 'حفظ التعديلات',
            icon: Symbols.save_rounded,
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
