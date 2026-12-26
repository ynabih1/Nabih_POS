import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import 'receipt_canvas_service.dart';

class DiscoveredPrinter {
  const DiscoveredPrinter({
    required this.id,
    required this.name,
    required this.isBle,
    this.macAddress,
    this.bleDevice,
  });

  final String id;
  final String name;
  final bool isBle;
  final String? macAddress;
  final BluetoothDevice? bleDevice;
}

class PrinterResult {
  const PrinterResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

class ThermalPrinterService {
  static const List<String> _knownPrinterServiceUuids = <String>[
    '000018f0-0000-1000-8000-00805f9b34fb',
    '0000ff00-0000-1000-8000-00805f9b34fb',
    'e7810a71-73ae-499d-8c15-faa9aef0c3f2',
    '49535343-fe7d-4ae5-8fa9-9fafd205e455',
  ];

  static const int _bleChunkSize = 100;
  static const Duration _bleChunkDelay = Duration(milliseconds: 18);

  DiscoveredPrinter? _connectedPrinter;
  BluetoothCharacteristic? _bleWriteChar;

  bool get isConnected => _connectedPrinter != null;
  String? get connectedPrinterName => _connectedPrinter?.name;
  DiscoveredPrinter? get connectedPrinter => _connectedPrinter;

  Future<bool> ensurePermissions() async {
    try {
      final statuses = await <Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      final connectGranted =
          statuses[Permission.bluetoothConnect]?.isGranted ?? false;
      final scanGranted =
          statuses[Permission.bluetoothScan]?.isGranted ?? false;
      final legacyLocationGranted =
          statuses[Permission.locationWhenInUse]?.isGranted ?? false;

      if (connectGranted && scanGranted) return true;
      if (legacyLocationGranted) return true;

      final pluginPerm =
          await PrintBluetoothThermal.isPermissionBluetoothGranted;
      return pluginPerm;
    } catch (_) {
      try {
        return await PrintBluetoothThermal.isPermissionBluetoothGranted;
      } catch (_) {
        return false;
      }
    }
  }

  Future<List<DiscoveredPrinter>> scanPrinters() async {
    final hasPerm = await ensurePermissions();
    if (!hasPerm) {
      throw Exception('يرجى منح صلاحية الاتصال للبحث عن الطابعة الحرارية');
    }

    final map = <String, DiscoveredPrinter>{};

    // 1. الطابعات المقترنة عبر الاتصال القياسي (Classic SPP)
    try {
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (enabled) {
        final paired = await PrintBluetoothThermal.pairedBluetooths;
        for (final info in paired) {
          final mac = info.macAdress.trim();
          if (mac.isEmpty) continue;
          final displayName =
              info.name.trim().isEmpty ? 'طابعة حرارية ($mac)' : info.name.trim();
          map[mac] = DiscoveredPrinter(
            id: mac,
            name: displayName,
            isBle: false,
            macAddress: mac,
          );
        }
      }
    } catch (_) {
      // نتابع للبحث عن طابعات BLE إن تعذر جلب القائمة القياسية
    }

    // 2. البحث عن الطابعات عبر BLE GATT
    StreamSubscription<List<ScanResult>>? sub;
    try {
      final supported = await FlutterBluePlus.isSupported;
      if (supported) {
        final adapterState = await FlutterBluePlus.adapterState.first
            .timeout(const Duration(seconds: 2));
        if (adapterState == BluetoothAdapterState.on) {
          sub = FlutterBluePlus.scanResults.listen((List<ScanResult> results) {
            for (final r in results) {
              final id = r.device.remoteId.str;
              if (id.isEmpty) continue;
              final platformName = r.device.platformName.trim();
              final advName = r.device.advName.trim();
              final name = platformName.isNotEmpty
                  ? platformName
                  : advName.isNotEmpty
                      ? advName
                      : '';
              if (name.isEmpty) continue;
              map.putIfAbsent(
                id,
                () => DiscoveredPrinter(
                  id: id,
                  name: name,
                  isBle: true,
                  bleDevice: r.device,
                ),
              );
            }
          });

          await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));
          await Future<void>.delayed(const Duration(seconds: 6));
          await FlutterBluePlus.stopScan();
        }
      }
    } catch (_) {
      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {
        // تجاهل
      }
    } finally {
      await sub?.cancel();
    }

    return map.values.toList();
  }

  Future<PrinterResult> connect(DiscoveredPrinter printer) async {
    await disconnect();

    if (!printer.isBle && printer.macAddress != null) {
      try {
        final ok = await PrintBluetoothThermal.connect(
          macPrinterAddress: printer.macAddress!,
        );
        if (ok) {
          _connectedPrinter = printer;
          _bleWriteChar = null;
          return PrinterResult(
            success: true,
            message: 'تم الاتصال بالطابعة: ${printer.name}',
          );
        }
        return const PrinterResult(
          success: false,
          message: 'تعذر الاتصال بالطابعة الحرارية المختارة',
        );
      } catch (_) {
        return const PrinterResult(
          success: false,
          message: 'حدث خطأ أثناء الاتصال بالطابعة الحرارية',
        );
      }
    }

    // الاتصال عبر BLE GATT
    final device = printer.bleDevice;
    if (device == null) {
      return const PrinterResult(
        success: false,
        message: 'بيانات الطابعة غير مكتملة',
      );
    }

    try {
      await device.connect(
        timeout: const Duration(seconds: 10),
        autoConnect: false,
      );
      final services = await device.discoverServices();
      final writeChar = _findWritableCharacteristic(services);
      if (writeChar == null) {
        await device.disconnect();
        return const PrinterResult(
          success: false,
          message: 'لم يتم العثور على قناة طباعة متوافقة مع الطابعة',
        );
      }
      _connectedPrinter = printer;
      _bleWriteChar = writeChar;
      return PrinterResult(
        success: true,
        message: 'تم الاتصال بالطابعة: ${printer.name}',
      );
    } catch (_) {
      try {
        await device.disconnect();
      } catch (_) {
        // تجاهل
      }
      return const PrinterResult(
        success: false,
        message: 'تعذر الاتصال بالطابعة الحرارية اللاسلكية',
      );
    }
  }

  BluetoothCharacteristic? _findWritableCharacteristic(
    List<BluetoothService> services,
  ) {
    // الأولوية لخدمات الطابعات الحرارية الأربعة القياسية
    for (final targetUuid in _knownPrinterServiceUuids) {
      for (final service in services) {
        if (service.uuid.str.toLowerCase() == targetUuid) {
          for (final c in service.characteristics) {
            if (c.properties.write || c.properties.writeWithoutResponse) {
              return c;
            }
          }
        }
      }
    }

    // بحث احتياطي عن أي Characteristic قابل للكتابة
    for (final service in services) {
      for (final c in service.characteristics) {
        if (c.properties.write || c.properties.writeWithoutResponse) {
          return c;
        }
      }
    }

    return null;
  }

  Future<void> disconnect() async {
    final current = _connectedPrinter;
    _connectedPrinter = null;
    final bleChar = _bleWriteChar;
    _bleWriteChar = null;

    if (current == null) return;

    if (current.isBle) {
      try {
        await (current.bleDevice ?? bleChar?.device)?.disconnect();
      } catch (_) {
        // تجاهل
      }
    } else {
      try {
        await PrintBluetoothThermal.disconnect;
      } catch (_) {
        // تجاهل
      }
    }
  }

  Future<bool> _sendRawBytes(List<int> bytes) async {
    final current = _connectedPrinter;
    if (current == null) return false;

    if (!current.isBle) {
      try {
        final ok = await PrintBluetoothThermal.writeBytes(bytes);
        return ok;
      } catch (_) {
        return false;
      }
    }

    final writeChar = _bleWriteChar;
    if (writeChar == null) return false;

    try {
      final withoutResp = writeChar.properties.writeWithoutResponse;
      for (int offset = 0; offset < bytes.length; offset += _bleChunkSize) {
        final end = (offset + _bleChunkSize < bytes.length)
            ? offset + _bleChunkSize
            : bytes.length;
        final chunk = bytes.sublist(offset, end);
        await writeChar.write(chunk, withoutResponse: withoutResp);
        await Future<void>.delayed(_bleChunkDelay);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  OrderModel buildInMemoryTestOrder(AppSettingsModel settings) {
    return OrderModel(
      id: 'test-receipt',
      invoiceNumber: 'TEST-001',
      orderType: OrderType.direct,
      date: DateTime.now(),
      customer: const CustomerModel.empty(),
      items: const <CartItemModel>[
        CartItemModel(
          id: 'test-item-1',
          productId: 'test-1',
          name: 'بند اختبار الطباعة الحرارية',
          pricePerUnit: 100,
          unitType: UnitType.piece,
          quantity: 1,
          weightGrams: 0,
          totalPrice: 100,
          mode: 'piece',
        ),
      ],
      subtotal: 100,
      deliveryFee: 0,
      total: 100,
      paidAmount: null,
      change: null,
    );
  }

  Future<PrinterResult> printOrder({
    required OrderModel order,
    required AppSettingsModel settings,
  }) async {
    if (!isConnected) {
      return const PrinterResult(
        success: false,
        message: 'يرجى الاتصال بالطابعة الحرارية أولاً من الإعدادات',
      );
    }

    try {
      final List<int> payload = settings.printMode == PrintMode.raster
          ? await _buildRasterEscPosBytes(order: order, settings: settings)
          : _buildCp864EscPosBytes(order: order, settings: settings);

      if (payload.isEmpty) {
        return const PrinterResult(
          success: false,
          message: 'تعذر تجهيز بيانات الفاتورة للطباعة',
        );
      }

      final ok = await _sendRawBytes(payload);
      if (ok) {
        return PrinterResult(
          success: true,
          message:
              'تمت طباعة الفاتورة #${AppFormatters.cleanInvoiceNumber(order.invoiceNumber)}',
        );
      }
      return const PrinterResult(
        success: false,
        message: 'فشل إرسال البيانات إلى الطابعة الحرارية',
      );
    } catch (_) {
      return const PrinterResult(
        success: false,
        message: 'حدث خطأ أثناء طباعة الفاتورة',
      );
    }
  }

  Future<List<int>> _buildRasterEscPosBytes({
    required OrderModel order,
    required AppSettingsModel settings,
  }) async {
    final raw = await ReceiptCanvasService.renderRawRgbaForPrint(
      order: order,
      settings: settings,
    );
    if (raw.rgba.isEmpty || raw.width <= 0 || raw.height <= 0) {
      return const <int>[];
    }

    final width = raw.width;
    final height = raw.height;
    final bytesPerRow = (width + 7) ~/ 8;
    final rasterData = Uint8List(bytesPerRow * height);
    final rgba = raw.rgba;

    for (int y = 0; y < height; y++) {
      final rowOffset = y * bytesPerRow;
      for (int x = 0; x < width; x++) {
        final pxOffset = (y * width + x) * 4;
        final a = rgba[pxOffset + 3];
        if (a < 128) continue;
        final r = rgba[pxOffset];
        final g = rgba[pxOffset + 1];
        final b = rgba[pxOffset + 2];
        final lum = 0.299 * r + 0.587 * g + 0.114 * b;
        if (lum < 140) {
          rasterData[rowOffset + (x >> 3)] |= (0x80 >> (x & 7));
        }
      }
    }

    final out = <int>[
      // Init
      0x1B, 0x40,
      // GS v 0 m xL xH yL yH
      0x1D, 0x76, 0x30, 0x00,
      bytesPerRow & 0xFF,
      (bytesPerRow >> 8) & 0xFF,
      height & 0xFF,
      (height >> 8) & 0xFF,
      ...rasterData,
      // Feed & Cut
      0x0A, 0x0A, 0x0A, 0x1D, 0x56, 0x41, 0x03,
    ];

    return out;
  }

  List<int> _buildCp864EscPosBytes({
    required OrderModel order,
    required AppSettingsModel settings,
  }) {
    final charsPerLine = settings.paperWidth == 80 ? 42 : 32;
    final lineSep = '-' * charsPerLine;
    final cleanInv = AppFormatters.cleanInvoiceNumber(order.invoiceNumber);
    final shopName = settings.shopName.trim().isEmpty
        ? 'Nabih POS'
        : settings.shopName.trim();

    final out = <int>[
      // Init + Select CodePage 864 (Arabic)
      0x1B, 0x40, 0x1B, 0x74, 0x16,
      // Center align
      0x1B, 0x61, 0x01,
    ];

    void addLine(String text) {
      out.addAll(_Cp864Encoder.encodeLine(text));
      out.add(0x0A);
    }

    addLine(shopName);
    if (settings.shopPhone.trim().isNotEmpty) {
      addLine(settings.shopPhone.trim());
    }
    addLine('#$cleanInv - ${order.orderType.label}');
    addLine(AppFormatters.formatDateTimeEn(order.date));
    addLine(lineSep);

    // Right align
    out.addAll(const <int>[0x1B, 0x61, 0x02]);

    if (order.customer.hasData) {
      if (order.customer.name.trim().isNotEmpty) {
        addLine('العميل: ${order.customer.name.trim()}');
      }
      if (order.customer.phone.trim().isNotEmpty) {
        addLine('هاتف: ${order.customer.phone.trim()}');
      }
      if (order.customer.address.trim().isNotEmpty) {
        addLine('العنوان: ${order.customer.address.trim()}');
      }
      if (order.customer.notes.trim().isNotEmpty) {
        addLine('ملاحظة: ${order.customer.notes.trim()}');
      }
      addLine(lineSep);
    }

    for (final item in order.items) {
      addLine(item.name);
      addLine(
        '${item.formattedQuantity} - ${AppFormatters.formatMoney(item.totalPrice)} ج.م',
      );
    }
    addLine(lineSep);

    addLine('المجموع الفرعي: ${AppFormatters.formatMoney(order.subtotal)} ج.م');
    if (order.orderType == OrderType.delivery || order.deliveryFee > 0) {
      final feeStr = order.deliveryFee == 0
          ? 'مجاني'
          : '${AppFormatters.formatMoney(order.deliveryFee)} ج.م';
      addLine('رسوم التوصيل: $feeStr');
    }
    addLine('الإجمالي النهائي: ${AppFormatters.formatMoney(order.total)} ج.م');

    if (order.paidAmount != null) {
      addLine('المدفوع: ${AppFormatters.formatMoney(order.paidAmount)} ج.م');
      addLine(
        'الباقي للعميل: ${AppFormatters.formatMoney(order.change ?? 0)} ج.م',
      );
    }

    if (settings.footerText.trim().isNotEmpty) {
      out.addAll(const <int>[0x1B, 0x61, 0x01]);
      addLine(lineSep);
      addLine(settings.footerText.trim());
    }

    // Feed & Cut
    out.addAll(const <int>[0x0A, 0x0A, 0x0A, 0x1D, 0x56, 0x41, 0x03]);
    return out;
  }
}

class _Cp864Encoder {
  _Cp864Encoder._();

  // (isolated, final, initial, medial) طبقاً لجدول IBM CP864 الرسمي
  static const Map<int, List<int>> _forms = <int, List<int>>{
    0x0621: <int>[0xC1, 0xC1, 0xC1, 0xC1], // ء
    0x0622: <int>[0xC2, 0xA2, 0xC2, 0xA2], // آ
    0x0623: <int>[0xC3, 0xA5, 0xC3, 0xA5], // أ
    0x0624: <int>[0xC4, 0xC4, 0xC4, 0xC4], // ؤ
    0x0625: <int>[0xC7, 0xA8, 0xC7, 0xA8], // إ
    0x0626: <int>[0xC6, 0xC6, 0xC6, 0xC6], // ئ
    0x0627: <int>[0xC7, 0xA8, 0xC7, 0xA8], // ا
    0x0628: <int>[0xA9, 0xA9, 0xC8, 0xC8], // ب
    0x0629: <int>[0xC9, 0xC9, 0xC9, 0xC9], // ة
    0x062A: <int>[0xAA, 0xAA, 0xCA, 0xCA], // ت
    0x062B: <int>[0xAB, 0xAB, 0xCB, 0xCB], // ث
    0x062C: <int>[0xAD, 0xAD, 0xCC, 0xCC], // ج
    0x062D: <int>[0xAE, 0xAE, 0xCD, 0xCD], // ح
    0x062E: <int>[0xAF, 0xAF, 0xCE, 0xCE], // خ
    0x062F: <int>[0xCF, 0xCF, 0xCF, 0xCF], // د
    0x0630: <int>[0xD0, 0xD0, 0xD0, 0xD0], // ذ
    0x0631: <int>[0xD1, 0xD1, 0xD1, 0xD1], // ر
    0x0632: <int>[0xD2, 0xD2, 0xD2, 0xD2], // ز
    0x0633: <int>[0xBC, 0xBC, 0xD3, 0xD3], // س
    0x0634: <int>[0xBD, 0xBD, 0xD4, 0xD4], // ش
    0x0635: <int>[0xBE, 0xBE, 0xD5, 0xD5], // ص
    0x0636: <int>[0xEB, 0xEB, 0xD6, 0xD6], // ض
    0x0637: <int>[0xD7, 0xD7, 0xD7, 0xD7], // ط
    0x0638: <int>[0xD8, 0xD8, 0xD8, 0xD8], // ظ
    0x0639: <int>[0xDF, 0xC5, 0xD9, 0xEC], // ع
    0x063A: <int>[0xEE, 0xED, 0xDA, 0xF7], // غ
    0x0640: <int>[0xE0, 0xE0, 0xE0, 0xE0], // ـ
    0x0641: <int>[0xBA, 0xBA, 0xE1, 0xE1], // ف
    0x0642: <int>[0xF8, 0xF8, 0xE2, 0xE2], // ق
    0x0643: <int>[0xFC, 0xFC, 0xE3, 0xE3], // ك
    0x0644: <int>[0xFB, 0xFB, 0xE4, 0xE4], // ل
    0x0645: <int>[0xEF, 0xEF, 0xE5, 0xE5], // م
    0x0646: <int>[0xF2, 0xF2, 0xE6, 0xE6], // ن
    0x0647: <int>[0xF3, 0xF3, 0xE7, 0xF4], // ه
    0x0648: <int>[0xE8, 0xE8, 0xE8, 0xE8], // و
    0x0649: <int>[0xE9, 0xF5, 0xE9, 0xF5], // ى
    0x064A: <int>[0xFD, 0xF6, 0xEA, 0xEA], // ي
  };

  static const Set<int> _nonLeftConnecting = <int>{
    0x0621,
    0x0622,
    0x0623,
    0x0624,
    0x0625,
    0x0627,
    0x0629,
    0x062F,
    0x0630,
    0x0631,
    0x0632,
    0x0648,
    0x0649,
  };

  static bool _isArabicLetter(int cp) => _forms.containsKey(cp);

  static bool _connectsLeft(int cp) =>
      _isArabicLetter(cp) && !_nonLeftConnecting.contains(cp);

  static bool _connectsRight(int cp) => _isArabicLetter(cp) && cp != 0x0621;

  static bool _isDiacritic(int cp) =>
      (cp >= 0x064B && cp <= 0x065F) || cp == 0x0670;

  static List<int> encodeLine(String input) {
    final cleaned = input.runes
        .where((int cp) => !_isDiacritic(cp))
        .toList();

    final hasArabic = cleaned.any(_isArabicLetter);
    if (!hasArabic) {
      return cleaned.map(_encodeSingleNonArabic).toList();
    }

    // تشكيل الحروف العربية إلى بايتات CP864 مع دمج لام-ألف
    final shaped = <int>[];
    final isRtlToken = <bool>[];

    for (int i = 0; i < cleaned.length; i++) {
      final cp = cleaned[i];
      if (_isArabicLetter(cp)) {
        final prevCp = i > 0 ? cleaned[i - 1] : 0;
        final nextCp = i + 1 < cleaned.length ? cleaned[i + 1] : 0;
        final connPrev = _connectsLeft(prevCp) && _connectsRight(cp);

        // دمج لام-ألف (لا / لأ / لآ / لإ)
        if (cp == 0x0644 &&
            (nextCp == 0x0627 ||
                nextCp == 0x0623 ||
                nextCp == 0x0622 ||
                nextCp == 0x0625)) {
          if (nextCp == 0x0622) {
            shaped.add(connPrev ? 0xFA : 0xF9);
          } else if (nextCp == 0x0623) {
            shaped.add(connPrev ? 0x9A : 0x99);
          } else {
            shaped.add(connPrev ? 0x9E : 0x9D);
          }
          isRtlToken.add(true);
          i++;
          continue;
        }

        final connNext = _connectsLeft(cp) && _connectsRight(nextCp);
        final formIndex = (connPrev && connNext)
            ? 3
            : connNext
                ? 2
                : connPrev
                    ? 1
                    : 0;
        shaped.add(_forms[cp]![formIndex]);
        isRtlToken.add(true);
      } else {
        shaped.add(_encodeSingleNonArabic(cp));
        isRtlToken.add(false);
      }
    }

    // عكس السطر بصرياً للطباعة من اليسار لليمين مع إبقاء الأرقام والحروف اللاتينية LTR
    final visual = <int>[];
    int idx = shaped.length - 1;
    while (idx >= 0) {
      if (!isRtlToken[idx] && _isLtrRunByte(shaped[idx])) {
        final end = idx;
        while (idx >= 0 && !isRtlToken[idx] && _isLtrRunByte(shaped[idx])) {
          idx--;
        }
        for (int k = idx + 1; k <= end; k++) {
          visual.add(shaped[k]);
        }
      } else {
        visual.add(shaped[idx]);
        idx--;
      }
    }

    return visual;
  }

  static bool _isLtrRunByte(int byte) {
    return (byte >= 0x30 && byte <= 0x39) || // 0-9
        (byte >= 0x41 && byte <= 0x5A) || // A-Z
        (byte >= 0x61 && byte <= 0x7A) || // a-z
        byte == 0x2E || // .
        byte == 0x2F || // /
        byte == 0x3A || // :
        byte == 0x23 || // #
        byte == 0x2D; // -
  }

  static int _encodeSingleNonArabic(int cp) {
    if (cp >= 0x20 && cp <= 0x7E) return cp;
    if (cp == 0x060C) return 0xAC; // ،
    if (cp == 0x061B) return 0xBB; // ؛
    if (cp == 0x061F) return 0xBF; // ؟
    if (cp == 0x00D7) return 0xDE; // ×
    if (cp >= 0x0660 && cp <= 0x0669) return 0xB0 + (cp - 0x0660);
    return 0x20;
  }
}
