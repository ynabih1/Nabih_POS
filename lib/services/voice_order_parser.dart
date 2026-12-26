import '../core/utils/formatters.dart';
import '../models/pos_models.dart';

enum _QtyMode { weight, amount, count }

class _QtyData {
  const _QtyData({
    required this.mode,
    required this.value,
  });

  final _QtyMode mode;
  final double value;
}

class _VoiceEntity {
  const _VoiceEntity.qty(this.qty)
      : product = null,
        isQty = true;

  const _VoiceEntity.product(this.product)
      : qty = null,
        isQty = false;

  final bool isQty;
  final _QtyData? qty;
  final ProductModel? product;
}

class _MatchResult {
  const _MatchResult({
    required this.entity,
    required this.length,
    this.score = 0,
  });

  final _VoiceEntity entity;
  final int length;
  final int score;
}

class VoiceOrderParser {
  VoiceOrderParser._();

  static int _idCounter = 0;

  static const Set<String> _nonProductWords = <String>{
    'قطع',
    'قطعه',
    'قطعتين',
    'علبه',
    'علب',
    'علبتين',
    'كيس',
    'اكياس',
    'كيسين',
    'ازازه',
    'زجاجه',
    'ازايز',
    'ازازتين',
    'زجاجتين',
    'باكو',
    'حبه',
    'كانز',
    'كيلو',
    'كيلوين',
    'جرام',
    'جم',
    'غرام',
    'نص',
    'نصف',
    'نوص',
    'نصو',
    'ربع',
    'رابع',
    'ربعو',
    'تمن',
    'ثمن',
    'توم',
    'ثوم',
    'طمن',
    'تمنو',
    'تلت',
    'ثلث',
    'الا',
    'جنيه',
    'جنيهات',
    'ج',
    'بلدي',
    'فاخر',
    'فاخره',
    'طبيعي',
    'ساده',
    'محمص',
    'قديم',
    'مملح',
    'مقرمش',
    'مطحون',
    'مستورد',
    'مستورده',
    'معدنيه',
    'حصي',
    'كبير',
    'كبيره',
    'صغير',
    'صغيره',
    'عايز',
    'عاوز',
    'هات',
    'اديني',
    'محتاج',
    'فقط',
    'بس',
    'لو',
    'سمحت',
    'من',
    'فضلك',
    'و',
    'كمان',
    'مع',
    'علي',
  };

  static const Set<String> _fillerWords = <String>{
    'و',
    'كمان',
    'عايز',
    'عاوز',
    'هات',
    'اديني',
    'محتاج',
    'لو',
    'سمحت',
    'من',
    'فضلك',
    'مع',
    'علي',
    'فقط',
    'بس',
  };

  static const Set<String> _pieceUnitWords = <String>{
    'علبه',
    'علب',
    'قطعه',
    'قطع',
    'ازازه',
    'زجاجه',
    'ازايز',
    'كيس',
    'اكياس',
    'باكو',
    'حبه',
    'كانز',
  };

  static const Map<String, int> _dualPieceWords = <String, int>{
    'قطعتين': 2,
    'علبتين': 2,
    'كيسين': 2,
    'ازازتين': 2,
    'زجاجتين': 2,
  };

  static const Map<String, double> _arabicNumberWords = <String, double>{
    'واحد': 1,
    'واحده': 1,
    'اتنين': 2,
    'اثنين': 2,
    'تنين': 2,
    'تلاته': 3,
    'ثلاثه': 3,
    'تلات': 3,
    'ثلاث': 3,
    'اربعه': 4,
    'اربع': 4,
    'خمسه': 5,
    'خمس': 5,
    'سته': 6,
    'ست': 6,
    'سبعه': 7,
    'سبع': 7,
    'تمانيه': 8,
    'ثمانيه': 8,
    'تمان': 8,
    'تسعه': 9,
    'تسع': 9,
    'عشره': 10,
    'عشر': 10,
    'عشرين': 20,
    'تلاتين': 30,
    'اربعين': 40,
    'خمسين': 50,
    'ستين': 60,
    'سبعين': 70,
    'تمانين': 80,
    'تسعين': 90,
    'ميتين': 200,
  };

  static const Map<String, double> _attachedAmounts = <String, double>{
    'بميه': 100,
    'بمائه': 100,
    'بخمسين': 50,
    'بعشرين': 20,
    'بعشره': 10,
    'بميتين': 200,
  };

  static const Set<String> _currencyWords = <String>{
    'جنيه',
    'جنيهات',
    'ج',
  };

  static const Set<String> _gramWords = <String>{
    'جرام',
    'جم',
    'غرام',
  };

  static final RegExp _attachedWawQtyRegex = RegExp(
    r'(^|\s)و(ربع|نص|نصف|نوص|توم|ثوم|تمن|ثمن|طمن|تلت|ثلث|كيلو|كيلوين|واحد|واحده|اتنين|اثنين|تنين|تلاته|ثلاثه|تلات|ثلاث|اربعه|اربع|خمسه|خمس|سته|ست|سبعه|سبع|تمانيه|ثمانيه|تمان|تسعه|تسع|عشره|عشر|ب|بميه|بمائه|بخمسين|بعشرين|بعشره|بميتين)(?=\s|$)',
  );

  static final RegExp _attachedWawNumRegex = RegExp(
    r'(^|\s)و(\d+(?:\.\d+)?)(?=\s|$)',
  );

  static final RegExp _attachedBaNumRegex = RegExp(
    r'(^|\s)ب(\d+(?:\.\d+)?)(?=\s|$)',
  );

  static String _nextCartItemId() {
    _idCounter = (_idCounter + 1) & 0xFFFF;
    return 'ci-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }

  static Set<String> _collectProductWords(List<ProductModel> products) {
    final words = <String>{};
    for (final p in products) {
      final norm = AppFormatters.normalizeArabic(p.name);
      for (final w in norm.split(RegExp(r'\s+'))) {
        if (w.length >= 2) {
          words.add(w);
        }
      }
    }
    return words;
  }

  static List<String> _tokenize(String rawText, List<ProductModel> products) {
    var s = AppFormatters.normalizeArabic(rawText);
    if (s.isEmpty) return const <String>[];

    // فصل حرف "و" الملتصق بالكميات والأوزان والأرقام بحدود متوافقة مع العربية
    s = s.replaceAllMapped(
      _attachedWawQtyRegex,
      (Match m) => '${m.group(1)}و ${m.group(2)}',
    );
    s = s.replaceAllMapped(
      _attachedWawNumRegex,
      (Match m) => '${m.group(1)}و ${m.group(2)}',
    );
    // فصل حرف "ب" الملتصق بالأرقام (مثل "ب50" أو "وب50")
    s = s.replaceAllMapped(
      _attachedBaNumRegex,
      (Match m) => '${m.group(1)}ب ${m.group(2)}',
    );

    final rawTokens = s
        .split(RegExp(r'\s+'))
        .where((String tok) => tok.isNotEmpty)
        .toList();

    // فصل حرف "و" الملتصق ببداية اسم صنف مسجل (مثل "ولب" -> "و" + "لب")
    final productWords = _collectProductWords(products);
    final result = <String>[];
    for (final tok in rawTokens) {
      if (tok.startsWith('و') && tok.length >= 3) {
        final rest = tok.substring(1);
        final restIsWater = rest == 'ميه' || rest == 'ماء' || rest == 'مياه';
        final waterInProducts = productWords.contains('ميه') ||
            productWords.contains('ماء') ||
            productWords.contains('مياه');
        if (!productWords.contains(tok) &&
            (productWords.contains(rest) || (restIsWater && waterInProducts))) {
          result.add('و');
          result.add(rest);
          continue;
        }
      }
      result.add(tok);
    }

    return result;
  }

  static double? _parseNumberToken(String token) {
    if (token.isEmpty) return null;
    if (RegExp(r'^\d+(?:\.\d+)?$').hasMatch(token)) {
      return double.tryParse(token);
    }
    return _arabicNumberWords[token];
  }

  static double? _fractionValue(String token) {
    if (token == 'نص' || token == 'نصف' || token == 'نوص') return 0.5;
    if (token == 'ربع' || token == 'رابع') return 0.25;
    if (token == 'تمن' ||
        token == 'ثمن' ||
        token == 'توم' ||
        token == 'ثوم' ||
        token == 'طمن') {
      return 0.125;
    }
    return null;
  }

  static _MatchResult? _matchQtyAt(List<String> tokens, int idx) {
    final t0 = idx < tokens.length ? tokens[idx] : '';
    final t1 = idx + 1 < tokens.length ? tokens[idx + 1] : '';
    final t2 = idx + 2 < tokens.length ? tokens[idx + 2] : '';
    final t3 = idx + 3 < tokens.length ? tokens[idx + 3] : '';

    final dual = _dualPieceWords[t0];
    if (dual != null) {
      return _MatchResult(
        entity: _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.count, value: dual.toDouble()),
        ),
        length: 1,
      );
    }

    if (t0 == 'كيلوين') {
      return const _MatchResult(
        entity: _VoiceEntity.qty(_QtyData(mode: _QtyMode.weight, value: 2000)),
        length: 1,
      );
    }
    if (t0 == 'كيلو' && t1 == 'و') {
      final frac = _fractionValue(t2);
      if (frac != null) {
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.weight, value: ((1 + frac) * 1000).roundToDouble()),
          ),
          length: 3,
        );
      }
    }
    if (t0 == 'كيلو' && t1 == 'الا' && t2 == 'ربع') {
      return const _MatchResult(
        entity: _VoiceEntity.qty(_QtyData(mode: _QtyMode.weight, value: 750)),
        length: 3,
      );
    }
    if (t0 == 'كيلو' &&
        t1 == 'الا' &&
        (t2 == 'تمن' || t2 == 'ثمن' || t2 == 'توم' || t2 == 'ثوم')) {
      return const _MatchResult(
        entity: _VoiceEntity.qty(_QtyData(mode: _QtyMode.weight, value: 875)),
        length: 3,
      );
    }
    if ((t0 == 'تلات' || t0 == 'ثلاث' || t0 == 'تلت') &&
        (t1 == 'ارباع' || t1 == 'اربع')) {
      return _MatchResult(
        entity: const _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.weight, value: 750),
        ),
        length: t2 == 'كيلو' ? 3 : 2,
      );
    }

    final attached = _attachedAmounts[t0];
    if (attached != null) {
      return _MatchResult(
        entity: _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.amount, value: attached),
        ),
        length: _currencyWords.contains(t1) ? 2 : 1,
      );
    }

    if (t0 == 'ب' || t0 == 'بمبلغ') {
      if (t1 == 'ميه' || t1 == 'مائه') {
        return _MatchResult(
          entity: const _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.amount, value: 100),
          ),
          length: _currencyWords.contains(t2) ? 3 : 2,
        );
      }
      final amount = _parseNumberToken(t1);
      if (amount != null && amount > 0) {
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.amount, value: amount),
          ),
          length: _currencyWords.contains(t2) ? 3 : 2,
        );
      }
    }

    // لا نحول "ميه" / "مائه" إلى الرقم 100 إلا إذا تبعها "جنيه" أو "جرام"
    if (t0 == 'ميه' || t0 == 'مائه') {
      if (_currencyWords.contains(t1)) {
        return const _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.amount, value: 100),
          ),
          length: 2,
        );
      }
      if (_gramWords.contains(t1)) {
        return const _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.weight, value: 100),
          ),
          length: 2,
        );
      }
      return null;
    }

    final num0 = _parseNumberToken(t0);
    if (num0 != null && num0 > 0) {
      if (_currencyWords.contains(t1)) {
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.amount, value: num0),
          ),
          length: 2,
        );
      }
      if (t1 == 'كيلو') {
        if (t2 == 'و') {
          final frac = _fractionValue(t3);
          if (frac != null) {
            return _MatchResult(
              entity: _VoiceEntity.qty(
                _QtyData(
                  mode: _QtyMode.weight,
                  value: ((num0 + frac) * 1000).roundToDouble(),
                ),
              ),
              length: 4,
            );
          }
        }
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.weight, value: (num0 * 1000).roundToDouble()),
          ),
          length: 2,
        );
      }
      // مثل "واحد ونص" أو "اتنين وربع"
      if (t1 == 'و') {
        final frac = _fractionValue(t2);
        if (frac != null) {
          return _MatchResult(
            entity: _VoiceEntity.qty(
              _QtyData(
                mode: _QtyMode.weight,
                value: ((num0 + frac) * 1000).roundToDouble(),
              ),
            ),
            length: t3 == 'كيلو' ? 4 : 3,
          );
        }
      }
      if (_gramWords.contains(t1)) {
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.weight, value: num0.roundToDouble()),
          ),
          length: 2,
        );
      }
      if (_pieceUnitWords.contains(t1)) {
        return _MatchResult(
          entity: _VoiceEntity.qty(
            _QtyData(mode: _QtyMode.count, value: num0.roundToDouble()),
          ),
          length: 2,
        );
      }
      return _MatchResult(
        entity: _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.count, value: num0),
        ),
        length: 1,
      );
    }

    if (t0 == 'كيلو') {
      return const _MatchResult(
        entity: _VoiceEntity.qty(_QtyData(mode: _QtyMode.weight, value: 1000)),
        length: 1,
      );
    }
    if (t0 == 'نص' || t0 == 'نصف' || t0 == 'نوص' || t0 == 'نصو') {
      return _MatchResult(
        entity: const _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.weight, value: 500),
        ),
        length: t1 == 'كيلو' ? 2 : 1,
      );
    }
    if (t0 == 'ربع' || t0 == 'رابع' || t0 == 'ربعو') {
      return _MatchResult(
        entity: const _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.weight, value: 250),
        ),
        length: t1 == 'كيلو' ? 2 : 1,
      );
    }
    if (t0 == 'تلت' || t0 == 'ثلث') {
      return _MatchResult(
        entity: const _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.weight, value: 333),
        ),
        length: t1 == 'كيلو' ? 2 : 1,
      );
    }
    if (t0 == 'تمن' ||
        t0 == 'ثمن' ||
        t0 == 'توم' ||
        t0 == 'ثوم' ||
        t0 == 'طمن' ||
        t0 == 'تمنو') {
      return _MatchResult(
        entity: const _VoiceEntity.qty(
          _QtyData(mode: _QtyMode.weight, value: 125),
        ),
        length: t1 == 'كيلو' ? 2 : 1,
      );
    }

    return null;
  }

  static String _softPhonetic(String word) {
    return word
        .replaceAll(RegExp(r'^ال'), '')
        .replaceAll('ث', 'ت')
        .replaceAll('ذ', 'د');
  }

  static int _scoreProductPhrase(String phrase, ProductModel product) {
    final prodNorm = AppFormatters.normalizeArabic(product.name);
    if (prodNorm.isEmpty) return 0;
    if (phrase == prodNorm) return 100;

    final phraseWords = phrase
        .split(RegExp(r'\s+'))
        .where((String w) => w.length >= 2)
        .toList();
    if (phraseWords.isEmpty) return 0;

    final prodAllWords = prodNorm
        .split(RegExp(r'\s+'))
        .where((String w) => w.length >= 2)
        .toList();

    final phraseSoft = phraseWords.map(_softPhonetic).join(' ');
    final prodSoft = prodAllWords.map(_softPhonetic).join(' ');
    if (phraseSoft == prodSoft) return 96;

    // رفض العبارات المكونة حصراً من كلمات عامة أو وصفية
    final hasDistinctiveWord =
        phraseWords.any((String w) => !_nonProductWords.contains(w));
    if (!hasDistinctiveWord) return 0;

    final prodDistinctiveWords = prodAllWords
        .where((String w) => !_nonProductWords.contains(w))
        .toList();
    if (prodDistinctiveWords.isEmpty) return 0;

    int matched = 0;
    int distinctiveMatched = 0;
    bool waterVariantMatch = false;

    for (final rawW in phraseWords) {
      final w = _softPhonetic(rawW);
      bool wordHit = false;

      for (final prodW in prodDistinctiveWords) {
        final pw = _softPhonetic(prodW);
        final isWaterAlias = (w == 'ميه' || w == 'ماء' || w == 'مياه') &&
            (pw == 'ميه' || pw == 'ماء' || pw == 'مياه');
        if (isWaterAlias) {
          wordHit = true;
          distinctiveMatched++;
          waterVariantMatch = true;
          break;
        }
        if (w == pw ||
            (w.length >= 3 &&
                pw.length >= 3 &&
                (pw.contains(w) || w.contains(pw)))) {
          wordHit = true;
          distinctiveMatched++;
          break;
        }
      }

      if (wordHit) {
        matched++;
      } else if (_nonProductWords.contains(rawW)) {
        // لا نسمح لكلمات الكميات/الأوصاف بالدخول في عبارة الصنف إلا إذا كانت موجودة فعلياً باسمه
        final existsInProductName =
            prodAllWords.any((String pw) => _softPhonetic(pw) == w);
        if (existsInProductName) {
          matched++;
        }
      }
    }

    if (matched == phraseWords.length && distinctiveMatched > 0) {
      return 30 + distinctiveMatched * 20 + (waterVariantMatch ? 5 : 0);
    }
    return 0;
  }

  static _MatchResult? _matchProductAt(
    List<String> tokens,
    int idx,
    List<ProductModel> products,
  ) {
    if (products.isEmpty) return null;

    // إذا بدأت الكلمة الحالية بكمية/وزن، لا نعتبرها صنفاً إلا إذا كان اسم الصنف يبدأ بها فعلاً
    final firstIsQty = _matchQtyAt(tokens, idx) != null;
    final firstSoft = _softPhonetic(tokens[idx]);

    _MatchResult? bestMatch;
    final remaining = tokens.length - idx;
    final maxLen = remaining < 4 ? remaining : 4;

    for (int len = maxLen; len >= 1; len--) {
      final slice = tokens.sublist(idx, idx + len);

      bool containsStop = false;
      for (int k = 1; k < slice.length; k++) {
        final tok = slice[k];
        if (_fillerWords.contains(tok)) {
          containsStop = true;
          break;
        }
        // نسمح بوجود "ثوم" أو "توم" ضمن عبارة من عدة كلمات فقط إذا كانت جزءاً من اسم صنف مسجل
        final isGarlicWord = tok == 'ثوم' || tok == 'توم';
        if (_matchQtyAt(tokens, idx + k) != null && !isGarlicWord) {
          containsStop = true;
          break;
        }
      }
      if (containsStop) continue;

      final phrase = slice.join(' ');
      final lastToken = slice.last;
      final endsWithBareGarlic =
          slice.length > 1 && (lastToken == 'توم' || lastToken == 'ثوم');

      for (final prod in products) {
        final prodNorm = AppFormatters.normalizeArabic(prod.name);
        if (firstIsQty) {
          final prodFirst = prodNorm.split(RegExp(r'\s+')).firstOrNull ?? '';
          if (_softPhonetic(prodFirst) != firstSoft) continue;
        }

        final score = _scoreProductPhrase(phrase, prod);
        if (score <= 0) continue;

        if (endsWithBareGarlic) {
          final prodHasGarlic =
              prodNorm.contains('ثوم') || prodNorm.contains('توم');
          if (!prodHasGarlic) continue;
        }

        if (bestMatch == null ||
            score > bestMatch.score ||
            (score == bestMatch.score && len > bestMatch.length)) {
          bestMatch = _MatchResult(
            entity: _VoiceEntity.product(prod),
            length: len,
            score: score,
          );
        }
      }
    }

    return bestMatch;
  }

  static CartItemModel _buildCartItem(
    ProductModel product,
    _QtyData? qty,
  ) {
    final unitPrice = product.pricePerUnit;

    if (product.isPiece) {
      int count = 1;
      if (qty != null) {
        if (qty.mode == _QtyMode.count) {
          count = qty.value.round().clamp(1, 9999);
        } else if (qty.mode == _QtyMode.amount && unitPrice > 0) {
          count = (qty.value / unitPrice).round().clamp(1, 9999);
        }
      }
      return CartItemModel(
        id: _nextCartItemId(),
        productId: product.id,
        name: product.name,
        pricePerUnit: unitPrice,
        unitType: UnitType.piece,
        quantity: count,
        weightGrams: 0,
        totalPrice: double.parse((count * unitPrice).toStringAsFixed(2)),
        mode: 'piece',
      );
    }

    if (qty != null && qty.mode == _QtyMode.amount) {
      final amount = double.parse(qty.value.toStringAsFixed(2));
      final grams = unitPrice > 0 ? ((amount / unitPrice) * 1000).round() : 0;
      return CartItemModel(
        id: _nextCartItemId(),
        productId: product.id,
        name: product.name,
        pricePerUnit: unitPrice,
        unitType: UnitType.weight,
        quantity: 1,
        weightGrams: grams,
        totalPrice: amount,
        mode: 'amount',
      );
    }

    int grams = 250;
    if (qty != null) {
      if (qty.mode == _QtyMode.weight) {
        grams = qty.value.round();
      } else if (qty.mode == _QtyMode.count) {
        grams = qty.value >= 50
            ? qty.value.round()
            : (qty.value * 1000).round();
      }
    }
    if (grams <= 0) grams = 250;

    final total = double.parse(((grams / 1000.0) * unitPrice).toStringAsFixed(2));
    return CartItemModel(
      id: _nextCartItemId(),
      productId: product.id,
      name: product.name,
      pricePerUnit: unitPrice,
      unitType: UnitType.weight,
      quantity: 1,
      weightGrams: grams,
      totalPrice: total,
      mode: 'weight',
    );
  }

  static List<CartItemModel> parse({
    required String rawText,
    required List<ProductModel> products,
  }) {
    final tokens = _tokenize(rawText, products);
    if (tokens.isEmpty || products.isEmpty) return const <CartItemModel>[];

    final rawEntities = <_VoiceEntity>[];
    int i = 0;

    while (i < tokens.length) {
      final tok = tokens[i];
      if (_fillerWords.contains(tok) || _pieceUnitWords.contains(tok)) {
        i++;
        continue;
      }

      final qtyMatch = _matchQtyAt(tokens, i);
      final prodMatch = _matchProductAt(tokens, i, products);

      if (prodMatch != null &&
          (qtyMatch == null || prodMatch.length > qtyMatch.length)) {
        rawEntities.add(prodMatch.entity);
        i += prodMatch.length;
      } else if (qtyMatch != null) {
        rawEntities.add(qtyMatch.entity);
        i += qtyMatch.length;
      } else {
        i++;
      }
    }

    // إزالة التكرار الفوري لنفس الصنف عند غياب كمية بينهما
    final entities = <_VoiceEntity>[];
    for (final cur in rawEntities) {
      final prev = entities.isNotEmpty ? entities.last : null;
      if (!cur.isQty &&
          prev != null &&
          !prev.isQty &&
          prev.product!.id == cur.product!.id) {
        continue;
      }
      entities.add(cur);
    }

    final results = <CartItemModel>[];
    final startsWithProdQty =
        entities.length >= 2 && !entities[0].isQty && entities[1].isQty;

    int idx = 0;
    _QtyData? pendingQty;

    while (idx < entities.length) {
      final curr = entities[idx];
      final next = idx + 1 < entities.length ? entities[idx + 1] : null;
      final afterNext = idx + 2 < entities.length ? entities[idx + 2] : null;

      if (curr.isQty) {
        pendingQty = curr.qty;
        idx++;
        continue;
      }

      final prod = curr.product!;
      if (pendingQty != null) {
        results.add(_buildCartItem(prod, pendingQty));
        pendingQty = null;
        idx++;
      } else if (next != null &&
          next.isQty &&
          (startsWithProdQty || afterNext == null || afterNext.isQty)) {
        results.add(_buildCartItem(prod, next.qty));
        idx += 2;
      } else {
        results.add(_buildCartItem(prod, null));
        idx++;
      }
    }

    return results;
  }
}
