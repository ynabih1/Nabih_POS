import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/pos_models.dart';

class RawRgbaReceipt {
  const RawRgbaReceipt({
    required this.rgba,
    required this.width,
    required this.height,
  });

  final Uint8List rgba;
  final int width;
  final int height;
}

class _RenderedReceiptImage {
  const _RenderedReceiptImage({
    required this.pngBytes,
    required this.width,
    required this.height,
  });

  final Uint8List pngBytes;
  final int width;
  final int height;
}

class _MeasuredItemRow {
  const _MeasuredItemRow({
    required this.item,
    required this.namePainter,
    required this.qtyPainter,
    required this.totalPainter,
    required this.rowHeight,
  });

  final CartItemModel item;
  final TextPainter namePainter;
  final TextPainter qtyPainter;
  final TextPainter totalPainter;
  final double rowHeight;

  void dispose() {
    namePainter.dispose();
    qtyPainter.dispose();
    totalPainter.dispose();
  }
}

class ReceiptCanvasService {
  ReceiptCanvasService._();

  static const Map<String, String> _code39Map = <String, String>{
    '0': 'nnnwwnwnn',
    '1': 'wnnwnnnnw',
    '2': 'nnwwnnnnw',
    '3': 'wnwwnnnnn',
    '4': 'nnnwwnnnw',
    '5': 'wnnwwnnnn',
    '6': 'nnwwwnnnn',
    '7': 'nnnwnnwnw',
    '8': 'wnnwnnwnn',
    '9': 'nnwwnnwnn',
    'A': 'wnnnnwnnw',
    'B': 'nnwnnwnnw',
    'C': 'wnwnnwnnn',
    'D': 'nnnnwwnnw',
    'E': 'wnnnwwnnn',
    'F': 'nnwnwwnnn',
    'G': 'nnnnnwwnw',
    'H': 'wnnnnwwnn',
    'I': 'nnwnnwwnn',
    'J': 'nnnnwwwnn',
    'K': 'wnnnnnnww',
    'L': 'nnwnnnnww',
    'M': 'wnwnnnnwn',
    'N': 'nnnnwnnww',
    'O': 'wnnnwnnwn',
    'P': 'nnwnwnnwn',
    'Q': 'nnnnnnwww',
    'R': 'wnnnnnwwn',
    'S': 'nnwnnnwwn',
    'T': 'nnnnwnwwn',
    'U': 'wwnnnnnnw',
    'V': 'nwwnnnnnw',
    'W': 'wwwnnnnnn',
    'X': 'nwnnwnnnw',
    'Y': 'wwnnwnnnn',
    'Z': 'nwwnwnnnn',
    '-': 'nwnnnnwnw',
    '.': 'wwnnnnwnn',
    ' ': 'nwwnnnwnn',
    '*': 'nwnnwnwnn',
  };

  static Future<void> _ensureFontsLoaded() async {
    try {
      GoogleFonts.cairo(fontWeight: FontWeight.w600);
      GoogleFonts.cairo(fontWeight: FontWeight.w700);
      GoogleFonts.cairo(fontWeight: FontWeight.w800);
      GoogleFonts.outfit(fontWeight: FontWeight.w600);
      GoogleFonts.outfit(fontWeight: FontWeight.w700);
      GoogleFonts.outfit(fontWeight: FontWeight.w800);
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 4));
    } catch (_) {
      // في حال عدم توفر الاتصال نتابع بالخط الاحتياطي للنظام
    }
  }

  static TextPainter _makePainter({
    required String text,
    required TextStyle style,
    required ui.TextDirection direction,
    TextAlign align = TextAlign.right,
    double maxWidth = double.infinity,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textAlign: align,
    );
    tp.layout(maxWidth: maxWidth);
    return tp;
  }

  static Future<ui.Image> _renderUiImage({
    required OrderModel order,
    required AppSettingsModel settings,
    required bool forPrint,
  }) async {
    await _ensureFontsLoaded();

    final is80 = settings.paperWidth == 80;
    final double logicalW = is80 ? 576.0 : 384.0;
    final double dpr = forPrint ? 1.0 : 2.0;
    final double pad = is80 ? 22.0 : 16.0;
    final double innerW = logicalW - (pad * 2);
    final double s = is80 ? 1.24 : 1.0;

    final Color bgColor = const Color(0xFFFFFFFF);
    final Color inkColor =
        forPrint ? const Color(0xFF000000) : AppColors.onSurface;
    final Color mutedColor =
        forPrint ? const Color(0xFF000000) : AppColors.receiptMuted;
    final Color cardBg =
        forPrint ? const Color(0xFFFFFFFF) : AppColors.receiptCardBg;
    final Color elevatedBg =
        forPrint ? const Color(0xFFFFFFFF) : AppColors.receiptElevatedBg;
    final Color chipBg =
        forPrint ? const Color(0xFFFFFFFF) : AppColors.receiptChipBg;
    final Color dividerColor =
        forPrint ? const Color(0xFF000000) : AppColors.receiptDivider;
    final Color dividerStrong =
        forPrint ? const Color(0xFF000000) : AppColors.receiptDividerStrong;

    TextStyle ar(double size, FontWeight weight, Color color) =>
        AppTextStyles.ar(size: size * s, weight: weight, color: color);

    TextStyle numStyle(double size, FontWeight weight, Color color) =>
        AppTextStyles.num(size: size * s, weight: weight, color: color);

    final shopName = settings.shopName.trim().isEmpty
        ? 'Nabih POS'
        : settings.shopName.trim();
    final shopPhone = settings.shopPhone.trim();
    final footerText = settings.footerText.trim();
    final cleanInvNum = AppFormatters.cleanInvoiceNumber(order.invoiceNumber);
    final orderTypeLabel = order.orderType.label;
    final dateText = AppFormatters.formatDateTimeEn(order.date);

    final double cardPad = 14.0 * s;
    final double cardRadius = 18.0 * s;
    final double cardInnerW = innerW - (cardPad * 2);
    final double colNameMaxW = (cardInnerW * 0.50) - 4.0;
    final double colQtyMaxW = cardInnerW * 0.25;
    final double colTotalMaxW = cardInnerW * 0.25;

    final shopNamePainter = _makePainter(
      text: shopName,
      style: ar(22, FontWeight.w800, inkColor),
      direction: ui.TextDirection.rtl,
      align: TextAlign.center,
      maxWidth: innerW,
    );

    final TextPainter? shopPhonePainter = shopPhone.isEmpty
        ? null
        : _makePainter(
            text: shopPhone,
            style: numStyle(13.5, FontWeight.w600, mutedColor),
            direction: ui.TextDirection.ltr,
            align: TextAlign.center,
            maxWidth: innerW,
          );

    final invChipPainter = _makePainter(
      text: '#$cleanInvNum',
      style: numStyle(12, FontWeight.w700, inkColor),
      direction: ui.TextDirection.ltr,
      align: TextAlign.center,
    );
    final typeChipPainter = _makePainter(
      text: orderTypeLabel,
      style: ar(11.5, FontWeight.w700, inkColor),
      direction: ui.TextDirection.rtl,
      align: TextAlign.center,
    );
    final dateChipPainter = _makePainter(
      text: dateText,
      style: numStyle(11.5, FontWeight.w600, mutedColor),
      direction: ui.TextDirection.ltr,
      align: TextAlign.center,
    );

    final hasCust = order.customer.hasData;
    final custLabelPainter = hasCust
        ? _makePainter(
            text: 'بيانات العميل',
            style: ar(11, FontWeight.w700, mutedColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final custPhonePainter = (hasCust && order.customer.phone.trim().isNotEmpty)
        ? _makePainter(
            text: order.customer.phone.trim(),
            style: numStyle(13, FontWeight.w700, inkColor),
            direction: ui.TextDirection.ltr,
          )
        : null;
    final double custNameMaxW = custPhonePainter != null
        ? (cardInnerW - custPhonePainter.width - 10 * s).clamp(60.0, cardInnerW)
        : cardInnerW;
    final custNamePainter = (hasCust && order.customer.name.trim().isNotEmpty)
        ? _makePainter(
            text: order.customer.name.trim(),
            style: ar(14, FontWeight.w800, inkColor),
            direction: ui.TextDirection.rtl,
            maxWidth: custNameMaxW,
          )
        : null;
    final custAddressPainter =
        (hasCust && order.customer.address.trim().isNotEmpty)
            ? _makePainter(
                text: order.customer.address.trim(),
                style: ar(12.5, FontWeight.w600, inkColor),
                direction: ui.TextDirection.rtl,
                maxWidth: cardInnerW,
              )
            : null;
    final custNotesPainter = (hasCust && order.customer.notes.trim().isNotEmpty)
        ? _makePainter(
            text: 'ملاحظة: ${order.customer.notes.trim()}',
            style: ar(12, FontWeight.w600, mutedColor),
            direction: ui.TextDirection.rtl,
            maxWidth: cardInnerW,
          )
        : null;

    final colHeaderName = _makePainter(
      text: 'الصنف',
      style: ar(11.5, FontWeight.w700, mutedColor),
      direction: ui.TextDirection.rtl,
    );
    final colHeaderQty = _makePainter(
      text: 'الكمية',
      style: ar(11.5, FontWeight.w700, mutedColor),
      direction: ui.TextDirection.rtl,
      align: TextAlign.center,
    );
    final colHeaderTotal = _makePainter(
      text: 'الإجمالي',
      style: ar(11.5, FontWeight.w700, mutedColor),
      direction: ui.TextDirection.rtl,
      align: TextAlign.left,
    );

    final itemRows = order.items.map((CartItemModel item) {
      final nameP = _makePainter(
        text: item.name,
        style: ar(13, FontWeight.w700, inkColor),
        direction: ui.TextDirection.rtl,
        maxWidth: colNameMaxW,
      );
      final qtyP = _makePainter(
        text: item.formattedQuantity,
        style: numStyle(12, FontWeight.w600, mutedColor),
        direction: ui.TextDirection.rtl,
        align: TextAlign.center,
        maxWidth: colQtyMaxW,
      );
      final totalP = _makePainter(
        text: AppFormatters.formatMoney(item.totalPrice),
        style: numStyle(13, FontWeight.w700, inkColor),
        direction: ui.TextDirection.ltr,
        align: TextAlign.left,
        maxWidth: colTotalMaxW,
      );
      double maxH = nameP.height;
      if (qtyP.height > maxH) maxH = qtyP.height;
      if (totalP.height > maxH) maxH = totalP.height;
      return _MeasuredItemRow(
        item: item,
        namePainter: nameP,
        qtyPainter: qtyP,
        totalPainter: totalP,
        rowHeight: maxH,
      );
    }).toList();

    final showDelivery =
        order.orderType == OrderType.delivery || order.deliveryFee > 0;
    final hasPaid = order.paidAmount != null;

    final subLabel = _makePainter(
      text: 'المجموع الفرعي',
      style: ar(12.5, FontWeight.w600, mutedColor),
      direction: ui.TextDirection.rtl,
    );
    final subValue = _makePainter(
      text: '${AppFormatters.formatMoney(order.subtotal)} ج.م',
      style: numStyle(13, FontWeight.w700, inkColor),
      direction: ui.TextDirection.rtl,
    );
    final delLabel = showDelivery
        ? _makePainter(
            text: 'رسوم التوصيل',
            style: ar(12.5, FontWeight.w600, mutedColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final delValue = showDelivery
        ? _makePainter(
            text: order.deliveryFee == 0
                ? 'مجاني'
                : '${AppFormatters.formatMoney(order.deliveryFee)} ج.م',
            style: numStyle(13, FontWeight.w700, inkColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final totalLabel = _makePainter(
      text: 'الإجمالي النهائي',
      style: ar(15, FontWeight.w800, inkColor),
      direction: ui.TextDirection.rtl,
    );
    final totalValue = _makePainter(
      text: '${AppFormatters.formatMoney(order.total)} ج.م',
      style: numStyle(19, FontWeight.w800, inkColor),
      direction: ui.TextDirection.rtl,
    );
    final paidLabel = hasPaid
        ? _makePainter(
            text: 'المدفوع',
            style: ar(12, FontWeight.w600, mutedColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final paidValue = hasPaid
        ? _makePainter(
            text: '${AppFormatters.formatMoney(order.paidAmount)} ج.م',
            style: numStyle(12.5, FontWeight.w700, inkColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final changeLabel = hasPaid
        ? _makePainter(
            text: 'الباقي للعميل',
            style: ar(12, FontWeight.w700, mutedColor),
            direction: ui.TextDirection.rtl,
          )
        : null;
    final changeValue = hasPaid
        ? _makePainter(
            text: '${AppFormatters.formatMoney(order.change ?? 0)} ج.م',
            style: numStyle(13, FontWeight.w800, inkColor),
            direction: ui.TextDirection.rtl,
          )
        : null;

    final bcSanitized =
        cleanInvNum.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z\-. ]'), '');
    final bcText = bcSanitized.isEmpty ? '1001' : bcSanitized;
    final bcLabelPainter = _makePainter(
      text: '#$bcText',
      style: numStyle(11.5, FontWeight.w600, mutedColor),
      direction: ui.TextDirection.ltr,
      align: TextAlign.center,
    );

    final footerPainter = footerText.isEmpty
        ? null
        : _makePainter(
            text: footerText,
            style: ar(12, FontWeight.w600, mutedColor),
            direction: ui.TextDirection.rtl,
            align: TextAlign.center,
            maxWidth: innerW - 8,
          );

    double drawPass(ui.Canvas? canvas) {
      double y = 22.0 * s;

      void drawChip(double x, double top, double w, double h, TextPainter tp) {
        if (canvas == null) return;
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(x, top, w, h),
          ui.Radius.circular(h / 2),
        );
        canvas.drawRRect(rect, ui.Paint()..color = chipBg);
        if (forPrint) {
          canvas.drawRRect(
            rect,
            ui.Paint()
              ..color = inkColor
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }
        tp.paint(
          canvas,
          ui.Offset(x + (w - tp.width) / 2, top + (h - tp.height) / 2),
        );
      }

      // 1. الهيدر
      if (canvas != null) {
        shopNamePainter.paint(
          canvas,
          ui.Offset((logicalW - shopNamePainter.width) / 2, y),
        );
      }
      y += shopNamePainter.height + (4.0 * s);

      if (shopPhonePainter != null) {
        if (canvas != null) {
          shopPhonePainter.paint(
            canvas,
            ui.Offset((logicalW - shopPhonePainter.width) / 2, y),
          );
        }
        y += shopPhonePainter.height + (6.0 * s);
      } else {
        y += 4.0 * s;
      }

      final double chipH = 26.0 * s;
      final double chipGap = 6.0 * s;
      final double invChipW = invChipPainter.width + (18.0 * s);
      final double typeChipW = typeChipPainter.width + (18.0 * s);
      final double dateChipW = dateChipPainter.width + (18.0 * s);
      final double singleRowW = invChipW + chipGap + typeChipW + chipGap + dateChipW;

      if (singleRowW <= innerW) {
        final double sx = (logicalW - singleRowW) / 2;
        drawChip(sx, y, invChipW, chipH, invChipPainter);
        drawChip(sx + invChipW + chipGap, y, typeChipW, chipH, typeChipPainter);
        drawChip(
          sx + invChipW + chipGap + typeChipW + chipGap,
          y,
          dateChipW,
          chipH,
          dateChipPainter,
        );
        y += chipH + (16.0 * s);
      } else {
        final double row1W = invChipW + chipGap + typeChipW;
        final double r1x = (logicalW - row1W) / 2;
        drawChip(r1x, y, invChipW, chipH, invChipPainter);
        drawChip(r1x + invChipW + chipGap, y, typeChipW, chipH, typeChipPainter);
        y += chipH + (6.0 * s);
        drawChip(
          (logicalW - dateChipW) / 2,
          y,
          dateChipW,
          chipH,
          dateChipPainter,
        );
        y += chipH + (16.0 * s);
      }

      // 2. بطاقة العميل (تُرسم فقط عند وجود بيانات عميل)
      if (hasCust && custLabelPainter != null) {
        double cardH = cardPad + custLabelPainter.height + (4.0 * s);
        final bool hasNameOrPhone =
            custNamePainter != null || custPhonePainter != null;
        if (hasNameOrPhone) {
          final double h1 = custNamePainter?.height ?? 0;
          final double h2 = custPhonePainter?.height ?? 0;
          cardH += (h1 > h2 ? h1 : h2) + (4.0 * s);
        }
        final bool hasBottom =
            custAddressPainter != null || custNotesPainter != null;
        if (hasBottom) {
          cardH += (12.0 * s);
          if (custAddressPainter != null) {
            cardH += custAddressPainter.height + (4.0 * s);
          }
          if (custNotesPainter != null) {
            cardH += custNotesPainter.height + (2.0 * s);
          }
        }
        cardH += cardPad;

        if (canvas != null) {
          final rrect = ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(pad, y, innerW, cardH),
            ui.Radius.circular(cardRadius),
          );
          canvas.drawRRect(rrect, ui.Paint()..color = cardBg);
          if (forPrint) {
            canvas.drawRRect(
              rrect,
              ui.Paint()
                ..color = inkColor
                ..style = ui.PaintingStyle.stroke
                ..strokeWidth = 1.5,
            );
          }

          double cy = y + cardPad;
          final double rightEdge = logicalW - pad - cardPad;
          final double leftEdge = pad + cardPad;

          custLabelPainter.paint(
            canvas,
            ui.Offset(rightEdge - custLabelPainter.width, cy),
          );
          cy += custLabelPainter.height + (4.0 * s);

          if (hasNameOrPhone) {
            final double rowH = (custNamePainter?.height ?? 0) >
                    (custPhonePainter?.height ?? 0)
                ? (custNamePainter?.height ?? 0)
                : (custPhonePainter?.height ?? 0);
            if (custNamePainter != null) {
              custNamePainter.paint(
                canvas,
                ui.Offset(rightEdge - custNamePainter.width, cy),
              );
            }
            if (custPhonePainter != null) {
              custPhonePainter.paint(
                canvas,
                ui.Offset(leftEdge, cy + (rowH - custPhonePainter.height) / 2),
              );
            }
            cy += rowH + (4.0 * s);
          }

          if (hasBottom) {
            cy += 4.0 * s;
            canvas.drawRect(
              ui.Rect.fromLTWH(leftEdge, cy, cardInnerW, 1.0),
              ui.Paint()..color = dividerColor,
            );
            cy += 8.0 * s;

            if (custAddressPainter != null) {
              custAddressPainter.paint(
                canvas,
                ui.Offset(rightEdge - custAddressPainter.width, cy),
              );
              cy += custAddressPainter.height + (4.0 * s);
            }
            if (custNotesPainter != null) {
              custNotesPainter.paint(
                canvas,
                ui.Offset(rightEdge - custNotesPainter.width, cy),
              );
            }
          }
        }
        y += cardH + (12.0 * s);
      }

      // 3. بطاقة الأصناف
      double headerH = colHeaderName.height;
      if (colHeaderQty.height > headerH) headerH = colHeaderQty.height;
      if (colHeaderTotal.height > headerH) headerH = colHeaderTotal.height;

      double itemsCardH = cardPad + headerH + (16.0 * s);
      for (int i = 0; i < itemRows.length; i++) {
        itemsCardH += itemRows[i].rowHeight;
        if (i < itemRows.length - 1) {
          itemsCardH += 15.0 * s;
        }
      }
      itemsCardH += cardPad;

      if (canvas != null) {
        final rrect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(pad, y, innerW, itemsCardH),
          ui.Radius.circular(cardRadius),
        );
        canvas.drawRRect(rrect, ui.Paint()..color = cardBg);
        if (forPrint) {
          canvas.drawRRect(
            rrect,
            ui.Paint()
              ..color = inkColor
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }

        double iy = y + cardPad;
        final double rightEdge = logicalW - pad - cardPad;
        final double leftEdge = pad + cardPad;
        final double qtyColCenter =
            leftEdge + colTotalMaxW + (colQtyMaxW / 2);

        colHeaderName.paint(
          canvas,
          ui.Offset(rightEdge - colHeaderName.width, iy),
        );
        colHeaderQty.paint(
          canvas,
          ui.Offset(qtyColCenter - (colHeaderQty.width / 2), iy),
        );
        colHeaderTotal.paint(canvas, ui.Offset(leftEdge, iy));
        iy += headerH + (7.0 * s);

        canvas.drawRect(
          ui.Rect.fromLTWH(leftEdge, iy, cardInnerW, 1.0),
          ui.Paint()..color = dividerColor,
        );
        iy += 9.0 * s;

        for (int i = 0; i < itemRows.length; i++) {
          final row = itemRows[i];
          row.namePainter.paint(
            canvas,
            ui.Offset(rightEdge - row.namePainter.width, iy),
          );
          row.qtyPainter.paint(
            canvas,
            ui.Offset(qtyColCenter - (row.qtyPainter.width / 2), iy + 1),
          );
          row.totalPainter.paint(canvas, ui.Offset(leftEdge, iy + 1));

          iy += row.rowHeight;
          if (i < itemRows.length - 1) {
            iy += 7.0 * s;
            canvas.drawRect(
              ui.Rect.fromLTWH(leftEdge, iy, cardInnerW, 1.0),
              ui.Paint()..color = dividerColor,
            );
            iy += 8.0 * s;
          }
        }
      }
      y += itemsCardH + (12.0 * s);

      // 4. حاوية الإجماليات البارزة (إطار مزدوج عند الطباعة)
      double totalsH = cardPad;
      final double subRowH =
          subLabel.height > subValue.height ? subLabel.height : subValue.height;
      totalsH += subRowH + (6.0 * s);

      double delRowH = 0;
      if (showDelivery && delLabel != null && delValue != null) {
        delRowH =
            delLabel.height > delValue.height ? delLabel.height : delValue.height;
        totalsH += delRowH + (8.0 * s);
      }

      totalsH += 10.0 * s;
      final double totalRowH = totalLabel.height > totalValue.height
          ? totalLabel.height
          : totalValue.height;
      totalsH += totalRowH;

      double paidRowH = 0;
      double changeRowH = 0;
      if (hasPaid &&
          paidLabel != null &&
          paidValue != null &&
          changeLabel != null &&
          changeValue != null) {
        paidRowH = paidLabel.height > paidValue.height
            ? paidLabel.height
            : paidValue.height;
        changeRowH = changeLabel.height > changeValue.height
            ? changeLabel.height
            : changeValue.height;
        totalsH += (10.0 * s) + paidRowH + (4.0 * s) + changeRowH;
      }
      totalsH += cardPad;

      if (canvas != null) {
        final outerRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(pad, y, innerW, totalsH),
          ui.Radius.circular(cardRadius),
        );
        canvas.drawRRect(outerRect, ui.Paint()..color = elevatedBg);
        if (forPrint) {
          canvas.drawRRect(
            outerRect,
            ui.Paint()
              ..color = inkColor
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
          final double inset = 3.5 * s;
          final innerRect = ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(
              pad + inset,
              y + inset,
              innerW - inset * 2,
              totalsH - inset * 2,
            ),
            ui.Radius.circular((cardRadius - inset).clamp(8.0, cardRadius)),
          );
          canvas.drawRRect(
            innerRect,
            ui.Paint()
              ..color = inkColor
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }

        double ty = y + cardPad;
        final double rightEdge = logicalW - pad - cardPad;
        final double leftEdge = pad + cardPad;

        subLabel.paint(
          canvas,
          ui.Offset(rightEdge - subLabel.width, ty + (subRowH - subLabel.height) / 2),
        );
        subValue.paint(
          canvas,
          ui.Offset(leftEdge, ty + (subRowH - subValue.height) / 2),
        );
        ty += subRowH + (6.0 * s);

        if (showDelivery && delLabel != null && delValue != null) {
          delLabel.paint(
            canvas,
            ui.Offset(rightEdge - delLabel.width, ty + (delRowH - delLabel.height) / 2),
          );
          delValue.paint(
            canvas,
            ui.Offset(leftEdge, ty + (delRowH - delValue.height) / 2),
          );
          ty += delRowH + (8.0 * s);
        }

        canvas.drawRect(
          ui.Rect.fromLTWH(leftEdge, ty, cardInnerW, forPrint ? 1.5 : 1.0),
          ui.Paint()..color = dividerStrong,
        );
        ty += 10.0 * s;

        totalLabel.paint(
          canvas,
          ui.Offset(
            rightEdge - totalLabel.width,
            ty + (totalRowH - totalLabel.height) / 2,
          ),
        );
        totalValue.paint(
          canvas,
          ui.Offset(leftEdge, ty + (totalRowH - totalValue.height) / 2),
        );
        ty += totalRowH;

        if (hasPaid &&
            paidLabel != null &&
            paidValue != null &&
            changeLabel != null &&
            changeValue != null) {
          ty += 10.0 * s;
          paidLabel.paint(
            canvas,
            ui.Offset(
              rightEdge - paidLabel.width,
              ty + (paidRowH - paidLabel.height) / 2,
            ),
          );
          paidValue.paint(
            canvas,
            ui.Offset(leftEdge, ty + (paidRowH - paidValue.height) / 2),
          );
          ty += paidRowH + (4.0 * s);

          changeLabel.paint(
            canvas,
            ui.Offset(
              rightEdge - changeLabel.width,
              ty + (changeRowH - changeLabel.height) / 2,
            ),
          );
          changeValue.paint(
            canvas,
            ui.Offset(leftEdge, ty + (changeRowH - changeValue.height) / 2),
          );
        }
      }
      y += totalsH + (18.0 * s);

      // 5. باركود Code 39 حقيقي + التذييل
      final encoded = '*$bcText*';
      final double narrow = is80 ? 2.2 : 1.6;
      final double wide = narrow * 2.5;
      double bcWidth = 0;
      for (int ci = 0; ci < encoded.length; ci++) {
        final pat = _code39Map[encoded[ci]] ?? _code39Map[' ']!;
        for (int bi = 0; bi < pat.length; bi++) {
          bcWidth += pat[bi] == 'w' ? wide : narrow;
        }
        bcWidth += narrow;
      }
      final double bcH = 40.0 * s;

      if (canvas != null) {
        final barPaint = ui.Paint()..color = inkColor;
        double bx = (logicalW - bcWidth) / 2;
        for (int ci = 0; ci < encoded.length; ci++) {
          final pat = _code39Map[encoded[ci]] ?? _code39Map[' ']!;
          for (int bi = 0; bi < pat.length; bi++) {
            final double bw = pat[bi] == 'w' ? wide : narrow;
            if (bi.isEven) {
              canvas.drawRect(ui.Rect.fromLTWH(bx, y, bw, bcH), barPaint);
            }
            bx += bw;
          }
          bx += narrow;
        }
      }
      y += bcH + (6.0 * s);

      if (canvas != null) {
        bcLabelPainter.paint(
          canvas,
          ui.Offset((logicalW - bcLabelPainter.width) / 2, y),
        );
      }
      y += bcLabelPainter.height + (12.0 * s);

      if (footerPainter != null) {
        if (canvas != null) {
          footerPainter.paint(
            canvas,
            ui.Offset((logicalW - footerPainter.width) / 2, y),
          );
        }
        y += footerPainter.height + (8.0 * s);
      }

      return y + (14.0 * s);
    }

    final double logicalH = drawPass(null).ceilToDouble();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(dpr, dpr);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, logicalW, logicalH),
      ui.Paint()..color = bgColor,
    );
    drawPass(canvas);

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (logicalW * dpr).round(),
      (logicalH * dpr).round(),
    );
    picture.dispose();

    // تحرير كافة TextPainters
    shopNamePainter.dispose();
    shopPhonePainter?.dispose();
    invChipPainter.dispose();
    typeChipPainter.dispose();
    dateChipPainter.dispose();
    custLabelPainter?.dispose();
    custNamePainter?.dispose();
    custPhonePainter?.dispose();
    custAddressPainter?.dispose();
    custNotesPainter?.dispose();
    colHeaderName.dispose();
    colHeaderQty.dispose();
    colHeaderTotal.dispose();
    for (final row in itemRows) {
      row.dispose();
    }
    subLabel.dispose();
    subValue.dispose();
    delLabel?.dispose();
    delValue?.dispose();
    totalLabel.dispose();
    totalValue.dispose();
    paidLabel?.dispose();
    paidValue?.dispose();
    changeLabel?.dispose();
    changeValue?.dispose();
    bcLabelPainter.dispose();
    footerPainter?.dispose();

    return image;
  }

  static Future<Uint8List> renderPreviewPng({
    required OrderModel order,
    required AppSettingsModel settings,
  }) async {
    final result = await _renderPngWithSize(
      order: order,
      settings: settings,
      forPrint: false,
    );
    return result.pngBytes;
  }

  static Future<_RenderedReceiptImage> _renderPngWithSize({
    required OrderModel order,
    required AppSettingsModel settings,
    required bool forPrint,
  }) async {
    final image = await _renderUiImage(
      order: order,
      settings: settings,
      forPrint: forPrint,
    );
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List() ?? Uint8List(0);
      return _RenderedReceiptImage(
        pngBytes: bytes,
        width: image.width,
        height: image.height,
      );
    } finally {
      image.dispose();
    }
  }

  static Future<RawRgbaReceipt> renderRawRgbaForPrint({
    required OrderModel order,
    required AppSettingsModel settings,
  }) async {
    final image = await _renderUiImage(
      order: order,
      settings: settings,
      forPrint: true,
    );
    try {
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final bytes = byteData?.buffer.asUint8List() ?? Uint8List(0);
      return RawRgbaReceipt(
        rgba: bytes,
        width: image.width,
        height: image.height,
      );
    } finally {
      image.dispose();
    }
  }

  static Future<void> printOrSharePdf({
    required OrderModel order,
    required AppSettingsModel settings,
  }) async {
    final rendered = await _renderPngWithSize(
      order: order,
      settings: settings,
      forPrint: false,
    );
    if (rendered.pngBytes.isEmpty) return;

    final double widthPt = settings.paperWidth * PdfPageFormat.mm;
    final double heightPt = widthPt * (rendered.height / rendered.width);
    final pageFormat = PdfPageFormat(widthPt, heightPt, marginAll: 0);

    final doc = pw.Document();
    final memImage = pw.MemoryImage(rendered.pngBytes);

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context _) => pw.Center(
          child: pw.Image(memImage, fit: pw.BoxFit.contain),
        ),
      ),
    );

    final cleanInv = AppFormatters.cleanInvoiceNumber(order.invoiceNumber);
    final pdfBytes = await doc.save();

    await Printing.layoutPdf(
      name: 'receipt_$cleanInv.pdf',
      onLayout: (PdfPageFormat _) async => pdfBytes,
    );
  }
}
