class AppFormatters {
  AppFormatters._();

  static const String _arabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';
  static const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

  static String formatMoney(num? value) {
    final safe = (value ?? 0).toDouble();
    return safe.toStringAsFixed(2);
  }

  static String formatWeight(num? grams) {
    final g = (grams ?? 0).round();
    if (g >= 1000) {
      if (g % 1000 == 0) {
        return '${g ~/ 1000} كجم';
      }
      final kg = g / 1000.0;
      return '${kg.toStringAsFixed(2)} كجم';
    }
    return '$g جم';
  }

  static String formatQuantity({
    required bool isPiece,
    required int quantity,
    required int weightGrams,
  }) {
    if (isPiece) {
      final q = quantity < 1 ? 1 : quantity;
      final unitWord = (q >= 3 && q <= 10) ? 'قطع' : 'قطعة';
      return '$q $unitWord';
    }
    return formatWeight(weightGrams);
  }

  static String formatDateTimeEn(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'ص' : 'م';
    final hour12 = (dt.hour % 12 == 0) ? 12 : (dt.hour % 12);
    final hh = hour12.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$year/$month/$day $hh:$mm $period';
  }

  static String formatItemsCount(int count) {
    if (count == 1) return '1 صنف';
    if (count >= 2 && count <= 10) return '$count أصناف';
    return '$count صنف';
  }

  static String getInitialLetter(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'ع';
    return String.fromCharCode(clean.runes.first);
  }

  static String cleanInvoiceNumber(String raw) {
    final cleaned =
        raw.replaceFirst(RegExp(r'^DLV', caseSensitive: false), '').trim();
    return cleaned.isEmpty ? '1001' : cleaned;
  }

  static String normalizeArabic(String input) {
    if (input.trim().isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final ch = input[i];
      final arIdx = _arabicIndicDigits.indexOf(ch);
      if (arIdx != -1) {
        buffer.write(arIdx);
        continue;
      }
      final faIdx = _persianDigits.indexOf(ch);
      if (faIdx != -1) {
        buffer.write(faIdx);
        continue;
      }
      buffer.write(ch);
    }

    return buffer
        .toString()
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
        .replaceAll(RegExp(r'[^\u0600-\u06FF0-9a-zA-Z\s.]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
  }
}
