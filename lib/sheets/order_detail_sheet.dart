import 'dart:typed_data';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import '../services/receipt_canvas_service.dart';
import '../widgets/common_ui.dart';

Future<void> showOrderDetailSheet(
  BuildContext context, {
  required OrderModel order,
}) {
  return showM3ModalSheet<void>(
    context: context,
    builder: (BuildContext _) => _OrderDetailSheet(order: order),
  );
}

class _OrderDetailSheet extends StatefulWidget {
  const _OrderDetailSheet({
    required this.order,
  });

  final OrderModel order;

  @override
  State<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends State<_OrderDetailSheet> {
  late final Future<Uint8List> _previewFuture;
  bool _isPrintingThermal = false;
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<PosProvider>().settings;
    _previewFuture = ReceiptCanvasService.renderPreviewPng(
      order: widget.order,
      settings: settings,
    );
  }

  Future<void> _reprintThermal() async {
    if (_isPrintingThermal) return;
    final pos = context.read<PosProvider>();
    if (!pos.isPrinterConnected) {
      AppSnackbar.show(
        context,
        'يرجى الاتصال بالطابعة الحرارية أولاً من الإعدادات',
        icon: Symbols.warning_rounded,
      );
      return;
    }

    setState(() => _isPrintingThermal = true);
    try {
      final result = await pos.printOrder(widget.order);
      if (!mounted) return;
      AppSnackbar.show(
        context,
        result.message,
        icon: result.success ? Symbols.print_rounded : Symbols.warning_rounded,
      );
    } finally {
      if (mounted) setState(() => _isPrintingThermal = false);
    }
  }

  Future<void> _printPdf() async {
    if (_isGeneratingPdf) return;
    final pos = context.read<PosProvider>();
    setState(() => _isGeneratingPdf = true);
    try {
      await ReceiptCanvasService.printOrSharePdf(
        order: widget.order,
        settings: pos.settings,
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          'تعذر تجهيز ملف PDF للفاتورة',
          icon: Symbols.warning_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.read<PosProvider>();
    final cleanInv =
        AppFormatters.cleanInvoiceNumber(widget.order.invoiceNumber);
    final dtStr = AppFormatters.formatDateTimeEn(widget.order.date);

    return M3SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '#$cleanInv',
                        style: AppTextStyles.num(
                          size: 20,
                          weight: FontWeight.w800,
                          color: AppColors.onSurface,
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
              M3PillButton.error(
                label: 'حذف',
                icon: Symbols.delete_rounded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                fontSize: 12.5,
                iconSize: 17,
                onPressed: () {
                  pos.deleteOrder(widget.order.id);
                  Navigator.of(context).pop();
                  AppSnackbar.show(
                    context,
                    'تم حذف الفاتورة من السجل',
                    icon: Symbols.delete_rounded,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.05),
                    width: 1,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 28,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: FutureBuilder<Uint8List>(
                    future: _previewFuture,
                    builder: (
                      BuildContext _,
                      AsyncSnapshot<Uint8List> snapshot,
                    ) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          width: 280,
                          height: 220,
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        );
                      }
                      final bytes = snapshot.data;
                      if (snapshot.hasError ||
                          bytes == null ||
                          bytes.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 40,
                          ),
                          child: Text(
                            'تعذر عرض معاينة الفاتورة',
                            style: AppTextStyles.ar(
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        );
                      }
                      return Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: M3PillButton.primary(
                  label: _isPrintingThermal ? 'جاري الطباعة...' : 'إعادة الطباعة',
                  icon: Symbols.print_rounded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  fontSize: 14,
                  expanded: true,
                  onPressed: _isPrintingThermal ? null : _reprintThermal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: M3PillButton.tonal(
                  label:
                      _isGeneratingPdf ? 'جاري التجهيز...' : 'طباعة / مشاركة PDF',
                  icon: Symbols.description_rounded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 10,
                  ),
                  fontSize: 13,
                  expanded: true,
                  onPressed: _isGeneratingPdf ? null : _printPdf,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
