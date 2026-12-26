import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../models/pos_models.dart';
import '../services/storage_service.dart';
import '../services/thermal_printer_service.dart';
import '../services/voice_input_service.dart';
import '../services/voice_order_parser.dart';

class VoiceResultNotice {
  const VoiceResultNotice({
    required this.message,
    required this.kind,
  });

  final String message;
  final String kind; // 'mic' | 'info' | 'error'
}

class PosProvider extends ChangeNotifier {
  PosProvider({
    StorageService? storageService,
    ThermalPrinterService? printerService,
    VoiceInputService? voiceInputService,
  })  : _storageService = storageService ?? StorageService(),
        _printerService = printerService ?? ThermalPrinterService(),
        _voiceInputService = voiceInputService ?? VoiceInputService();

  final StorageService _storageService;
  final ThermalPrinterService _printerService;
  final VoiceInputService _voiceInputService;

  int _idCounter = 0;

  List<CategoryModel> _categories = <CategoryModel>[];
  List<ProductModel> _products = <ProductModel>[];
  List<CustomerModel> _customers = <CustomerModel>[];
  List<OrderModel> _orders = <OrderModel>[];
  AppSettingsModel _settings = const AppSettingsModel.defaults();

  int _activeTab = 0;
  String _posCategoryFilter = 'all';
  String _itemsCategoryFilter = 'all';

  final List<CartItemModel> _cart = <CartItemModel>[];
  OrderType _currentOrderType = OrderType.direct;
  String? _selectedCustomerId;
  double _deliveryFee = 0.0;

  bool _isVoiceListening = false;
  String _voiceLiveTranscript = '';
  double _voiceSoundLevel = 0.0;

  bool _isScanningPrinters = false;
  bool _isConnectingPrinter = false;
  List<DiscoveredPrinter> _discoveredPrinters = <DiscoveredPrinter>[];

  // Getters
  List<CategoryModel> get categories => List<CategoryModel>.unmodifiable(_categories);
  List<ProductModel> get products => List<ProductModel>.unmodifiable(_products);
  List<CustomerModel> get customers => List<CustomerModel>.unmodifiable(_customers);
  List<OrderModel> get orders => List<OrderModel>.unmodifiable(_orders);
  AppSettingsModel get settings => _settings;

  int get activeTab => _activeTab;
  String get posCategoryFilter => _posCategoryFilter;
  String get itemsCategoryFilter => _itemsCategoryFilter;

  List<CartItemModel> get cart => List<CartItemModel>.unmodifiable(_cart);
  OrderType get currentOrderType => _currentOrderType;
  String? get selectedCustomerId => _selectedCustomerId;
  double get deliveryFee => _deliveryFee;

  bool get isVoiceListening => _isVoiceListening;
  String get voiceLiveTranscript => _voiceLiveTranscript;
  double get voiceSoundLevel => _voiceSoundLevel;

  bool get isPrinterConnected => _printerService.isConnected;
  String? get connectedPrinterName => _printerService.connectedPrinterName;
  String? get connectedPrinterId => _printerService.connectedPrinter?.id;
  bool get isScanningPrinters => _isScanningPrinters;
  bool get isConnectingPrinter => _isConnectingPrinter;
  List<DiscoveredPrinter> get discoveredPrinters =>
      List<DiscoveredPrinter>.unmodifiable(_discoveredPrinters);

  double get cartSubtotal => _cart.fold<double>(
        0.0,
        (double sum, CartItemModel item) => sum + item.totalPrice,
      );

  double get effectiveDeliveryFee =>
      _currentOrderType == OrderType.delivery ? _deliveryFee : 0.0;

  double get cartTotal => cartSubtotal + effectiveDeliveryFee;

  CustomerModel? get selectedCustomer {
    final id = _selectedCustomerId;
    if (id == null) return null;
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<ProductModel> productsInCategory(String categoryId) {
    return _products
        .where((ProductModel p) => p.categoryId == categoryId)
        .toList();
  }

  List<CustomerModel> get sortedCustomers {
    final copy = List<CustomerModel>.from(_customers);
    copy.sort((CustomerModel a, CustomerModel b) => a.name.compareTo(b.name));
    return copy;
  }

  Map<String, List<CustomerModel>> get groupedCustomers {
    final map = <String, List<CustomerModel>>{};
    for (final c in sortedCustomers) {
      final letter = AppFormatters.getInitialLetter(c.name);
      map.putIfAbsent(letter, () => <CustomerModel>[]).add(c);
    }
    return map;
  }

  String _nextId(String prefix) {
    _idCounter = (_idCounter + 1) & 0xFFFF;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }

  Future<void> initialize() async {
    final snapshot = await _storageService.load();
    _categories = List<CategoryModel>.from(snapshot.categories);
    _products = List<ProductModel>.from(snapshot.products);
    _customers = List<CustomerModel>.from(snapshot.customers);
    _orders = List<OrderModel>.from(snapshot.orders);
    _settings = snapshot.settings;
    notifyListeners();
  }

  void _persist() {
    unawaited(
      _storageService.save(
        PosStateSnapshot(
          categories: _categories,
          products: _products,
          customers: _customers,
          orders: _orders,
          settings: _settings,
        ),
      ),
    );
  }

  // التنقل والتصفية
  void setTab(int index) {
    if (_activeTab == index) return;
    if (_isVoiceListening && index != 0) {
      unawaited(cancelVoiceRecording());
    }
    _activeTab = index;
    notifyListeners();
  }

  void setPosCategoryFilter(String categoryId) {
    _posCategoryFilter = categoryId;
    notifyListeners();
  }

  void setItemsCategoryFilter(String categoryId) {
    _itemsCategoryFilter = categoryId;
    notifyListeners();
  }

  // الإدخال الصوتي المباشر
  Future<void> toggleVoiceRecording({
    required void Function(VoiceResultNotice notice) onNotice,
  }) async {
    if (_isVoiceListening) {
      await confirmVoiceRecording();
      return;
    }

    await _voiceInputService.startListening(
      onTranscript: (String text) {
        _voiceLiveTranscript = text;
        notifyListeners();
      },
      onSoundLevel: (double level) {
        _voiceSoundLevel = level;
        notifyListeners();
      },
      onFinalResult: (String finalTranscript) {
        if (finalTranscript.trim().isEmpty) return;
        final added = applyVoiceTranscript(finalTranscript);
        if (added.isEmpty) {
          onNotice(
            const VoiceResultNotice(
              message: 'لم يتم التعرف على أصناف في التسجيل',
              kind: 'info',
            ),
          );
          return;
        }
        final msg = added.length == 1
            ? 'تمت إضافة ${added.first.name} للسلة'
            : 'تمت إضافة ${added.length} أصناف للسلة';
        onNotice(VoiceResultNotice(message: msg, kind: 'mic'));
      },
      onError: (String message) {
        _isVoiceListening = false;
        _voiceLiveTranscript = '';
        _voiceSoundLevel = 0.0;
        notifyListeners();
        onNotice(VoiceResultNotice(message: message, kind: 'error'));
      },
      onStopped: () {
        _isVoiceListening = false;
        _voiceLiveTranscript = '';
        _voiceSoundLevel = 0.0;
        notifyListeners();
      },
    );

    if (_voiceInputService.isListening) {
      _isVoiceListening = true;
      _voiceLiveTranscript = '';
      _voiceSoundLevel = 0.0;
      notifyListeners();
    }
  }

  Future<void> confirmVoiceRecording() async {
    await _voiceInputService.confirm();
  }

  Future<void> cancelVoiceRecording() async {
    await _voiceInputService.cancel();
    _isVoiceListening = false;
    _voiceLiveTranscript = '';
    _voiceSoundLevel = 0.0;
    notifyListeners();
  }

  List<CartItemModel> applyVoiceTranscript(String transcript) {
    final parsed = VoiceOrderParser.parse(
      rawText: transcript,
      products: _products,
    );
    for (final item in parsed) {
      addCartItem(item, notify: false);
    }
    if (parsed.isNotEmpty) {
      notifyListeners();
    }
    return parsed;
  }

  // السلة وإتمام الطلب
  void addCartItem(CartItemModel item, {bool notify = true}) {
    // عند إضافة صنف بالقطعة موجود مسبقاً في السلة تُزاد كميته بدلاً من تكرار الصف
    if (item.isPiece) {
      final idx = _cart.indexWhere(
        (CartItemModel e) => e.isPiece && e.productId == item.productId,
      );
      if (idx != -1) {
        final existing = _cart[idx];
        final newQty = existing.quantity + item.quantity;
        _cart[idx] = existing.copyWith(
          quantity: newQty,
          totalPrice: double.parse(
            (newQty * existing.pricePerUnit).toStringAsFixed(2),
          ),
        );
        if (notify) notifyListeners();
        return;
      }
    }
    _cart.add(item);
    if (notify) notifyListeners();
  }

  void updateCartItem(String cartItemId, CartItemModel updated) {
    final idx = _cart.indexWhere((CartItemModel e) => e.id == cartItemId);
    if (idx == -1) return;
    _cart[idx] = updated;
    notifyListeners();
  }

  void removeCartItem(String cartItemId) {
    _cart.removeWhere((CartItemModel e) => e.id == cartItemId);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  void setOrderType(OrderType type) {
    _currentOrderType = type;
    notifyListeners();
  }

  void setDeliveryFee(double fee) {
    _deliveryFee = fee < 0 ? 0.0 : fee;
    notifyListeners();
  }

  void selectCustomerForOrder(
    String? customerId, {
    bool switchToDelivery = false,
  }) {
    _selectedCustomerId = customerId;
    if (switchToDelivery && customerId != null) {
      _currentOrderType = OrderType.delivery;
    }
    notifyListeners();
  }

  String generateInvoiceNumber() {
    int maxNum = 1000;
    final digitRegex = RegExp(r'\d+');
    for (final order in _orders) {
      final match = digitRegex.firstMatch(order.invoiceNumber);
      if (match != null) {
        final val = int.tryParse(match.group(0)!) ?? 0;
        if (val > maxNum) maxNum = val;
      }
    }
    return '${maxNum + 1}';
  }

  OrderModel completeOrder({double? paidAmount}) {
    final subtotal = cartSubtotal;
    final effectiveFee = effectiveDeliveryFee;
    final total = subtotal + effectiveFee;
    final hasPaid = paidAmount != null && paidAmount > 0;
    final change =
        hasPaid ? (paidAmount - total > 0 ? paidAmount - total : 0.0) : null;

    final customer = _currentOrderType == OrderType.delivery
        ? (selectedCustomer ?? const CustomerModel.empty())
        : const CustomerModel.empty();

    final order = OrderModel(
      id: _nextId('ord'),
      invoiceNumber: generateInvoiceNumber(),
      orderType: _currentOrderType,
      date: DateTime.now(),
      customer: customer,
      items: List<CartItemModel>.from(_cart),
      subtotal: double.parse(subtotal.toStringAsFixed(2)),
      deliveryFee: double.parse(effectiveFee.toStringAsFixed(2)),
      total: double.parse(total.toStringAsFixed(2)),
      paidAmount: hasPaid ? double.parse(paidAmount.toStringAsFixed(2)) : null,
      change: hasPaid ? double.parse(change!.toStringAsFixed(2)) : null,
    );

    _orders.insert(0, order);
    _cart.clear();
    _selectedCustomerId = null;
    _currentOrderType = OrderType.direct;
    _deliveryFee = 0.0;

    _persist();
    notifyListeners();
    return order;
  }

  void deleteOrder(String orderId) {
    _orders.removeWhere((OrderModel o) => o.id == orderId);
    _persist();
    notifyListeners();
  }

  // الأقسام
  CategoryModel addCategory(String name) {
    final category = CategoryModel(
      id: _nextId('cat'),
      name: name.trim(),
    );
    _categories.add(category);
    _persist();
    notifyListeners();
    return category;
  }

  void updateCategory(String id, String name) {
    final idx = _categories.indexWhere((CategoryModel c) => c.id == id);
    if (idx == -1) return;
    _categories[idx] = _categories[idx].copyWith(name: name.trim());
    _persist();
    notifyListeners();
  }

  void deleteCategory(String id) {
    _categories.removeWhere((CategoryModel c) => c.id == id);
    _products.removeWhere((ProductModel p) => p.categoryId == id);
    if (_posCategoryFilter == id) _posCategoryFilter = 'all';
    if (_itemsCategoryFilter == id) _itemsCategoryFilter = 'all';
    _persist();
    notifyListeners();
  }

  // الأصناف
  ProductModel addProduct({
    required String name,
    required double pricePerUnit,
    required UnitType unitType,
    required String categoryId,
  }) {
    final product = ProductModel(
      id: _nextId('prod'),
      name: name.trim(),
      pricePerUnit: pricePerUnit,
      unitType: unitType,
      categoryId: categoryId,
    );
    _products.add(product);
    _persist();
    notifyListeners();
    return product;
  }

  void updateProduct(ProductModel updated) {
    final idx = _products.indexWhere((ProductModel p) => p.id == updated.id);
    if (idx == -1) return;
    _products[idx] = updated;
    _persist();
    notifyListeners();
  }

  void deleteProduct(String id) {
    _products.removeWhere((ProductModel p) => p.id == id);
    _persist();
    notifyListeners();
  }

  // العملاء
  CustomerModel addCustomer({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
    bool selectForCurrentOrder = false,
  }) {
    final customer = CustomerModel(
      id: _nextId('cust'),
      name: name.trim(),
      phone: phone.trim(),
      address: address.trim(),
      notes: notes.trim(),
    );
    _customers.add(customer);
    if (selectForCurrentOrder) {
      _selectedCustomerId = customer.id;
      _currentOrderType = OrderType.delivery;
    }
    _persist();
    notifyListeners();
    return customer;
  }

  void updateCustomer(CustomerModel updated) {
    final idx = _customers.indexWhere((CustomerModel c) => c.id == updated.id);
    if (idx == -1) return;
    _customers[idx] = updated;
    _persist();
    notifyListeners();
  }

  void deleteCustomer(String id) {
    _customers.removeWhere((CustomerModel c) => c.id == id);
    if (_selectedCustomerId == id) _selectedCustomerId = null;
    _persist();
    notifyListeners();
  }

  // الإعدادات
  void updateShopSettings({
    required String shopName,
    required String shopPhone,
    required String footerText,
  }) {
    _settings = _settings.copyWith(
      shopName: shopName.trim(),
      shopPhone: shopPhone.trim(),
      footerText: footerText.trim(),
    );
    _persist();
    notifyListeners();
  }

  void updatePaperWidth(int width) {
    _settings = _settings.copyWith(paperWidth: width == 80 ? 80 : 58);
    _persist();
    notifyListeners();
  }

  void updatePrintMode(PrintMode mode) {
    _settings = _settings.copyWith(printMode: mode);
    _persist();
    notifyListeners();
  }

  // الطابعة الحرارية
  Future<String?> scanPrinters() async {
    _isScanningPrinters = true;
    notifyListeners();
    try {
      _discoveredPrinters = await _printerService.scanPrinters();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isScanningPrinters = false;
      notifyListeners();
    }
  }

  Future<PrinterResult> connectPrinter(DiscoveredPrinter printer) async {
    _isConnectingPrinter = true;
    notifyListeners();
    try {
      final result = await _printerService.connect(printer);
      return result;
    } finally {
      _isConnectingPrinter = false;
      notifyListeners();
    }
  }

  Future<void> disconnectPrinter() async {
    await _printerService.disconnect();
    notifyListeners();
  }

  Future<PrinterResult> printOrder(OrderModel order) {
    return _printerService.printOrder(order: order, settings: _settings);
  }

  Future<PrinterResult> printTestReceipt() {
    final targetOrder = _orders.isNotEmpty
        ? _orders.first
        : _printerService.buildInMemoryTestOrder(_settings);
    return _printerService.printOrder(order: targetOrder, settings: _settings);
  }

  @override
  void dispose() {
    unawaited(_voiceInputService.dispose());
    unawaited(_printerService.disconnect());
    super.dispose();
  }
}
