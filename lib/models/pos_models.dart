import '../core/utils/formatters.dart';

enum UnitType {
  weight('weight'),
  piece('piece');

  const UnitType(this.value);
  final String value;

  static UnitType fromString(String? raw) {
    if (raw == 'piece') return UnitType.piece;
    return UnitType.weight;
  }
}

enum OrderType {
  direct('direct', 'بيع مباشر'),
  delivery('delivery', 'دليفري');

  const OrderType(this.value, this.label);
  final String value;
  final String label;

  static OrderType fromString(String? raw) {
    if (raw == 'delivery') return OrderType.delivery;
    return OrderType.direct;
  }
}

enum PrintMode {
  raster('raster'),
  cp864('cp864');

  const PrintMode(this.value);
  final String value;

  static PrintMode fromString(String? raw) {
    if (raw == 'cp864') return PrintMode.cp864;
    return PrintMode.raster;
  }
}

double _asDouble(Object? value, [double fallback = 0.0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? _asNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  CategoryModel copyWith({
    String? id,
    String? name,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
      };

  factory CategoryModel.fromJson(Map<String, Object?> json) {
    return CategoryModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
    );
  }
}

class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.pricePerUnit,
    required this.unitType,
    required this.categoryId,
  });

  final String id;
  final String name;
  final double pricePerUnit;
  final UnitType unitType;
  final String categoryId;

  bool get isPiece => unitType == UnitType.piece;

  String get unitPriceLabel => isPiece ? 'ج.م / قطعة' : 'ج.م / كجم';

  ProductModel copyWith({
    String? id,
    String? name,
    double? pricePerUnit,
    UnitType? unitType,
    String? categoryId,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      pricePerUnit: pricePerUnit ?? this.pricePerUnit,
      unitType: unitType ?? this.unitType,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'pricePerUnit': pricePerUnit,
        'unitType': unitType.value,
        'categoryId': categoryId,
      };

  factory ProductModel.fromJson(Map<String, Object?> json) {
    return ProductModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      pricePerUnit: _asDouble(json['pricePerUnit'] ?? json['pricePerKg']),
      unitType: UnitType.fromString(
        (json['unitType'] as String?) ?? (json['unit'] as String?),
      ),
      categoryId: (json['categoryId'] as String?) ?? '',
    );
  }
}

class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
  });

  const CustomerModel.empty()
      : id = '',
        name = '',
        phone = '',
        address = '',
        notes = '';

  final String id;
  final String name;
  final String phone;
  final String address;
  final String notes;

  bool get hasData =>
      name.trim().isNotEmpty ||
      phone.trim().isNotEmpty ||
      address.trim().isNotEmpty ||
      notes.trim().isNotEmpty;

  CustomerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'notes': notes,
      };

  factory CustomerModel.fromJson(Map<String, Object?> json) {
    return CustomerModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
    );
  }
}

class CartItemModel {
  const CartItemModel({
    required this.id,
    required this.productId,
    required this.name,
    required this.pricePerUnit,
    required this.unitType,
    required this.quantity,
    required this.weightGrams,
    required this.totalPrice,
    required this.mode,
  });

  final String id;
  final String productId;
  final String name;
  final double pricePerUnit;
  final UnitType unitType;
  final int quantity;
  final int weightGrams;
  final double totalPrice;
  final String mode;

  bool get isPiece => unitType == UnitType.piece || mode == 'piece';

  String get formattedQuantity => AppFormatters.formatQuantity(
        isPiece: isPiece,
        quantity: quantity,
        weightGrams: weightGrams,
      );

  CartItemModel copyWith({
    String? id,
    String? productId,
    String? name,
    double? pricePerUnit,
    UnitType? unitType,
    int? quantity,
    int? weightGrams,
    double? totalPrice,
    String? mode,
  }) {
    return CartItemModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      pricePerUnit: pricePerUnit ?? this.pricePerUnit,
      unitType: unitType ?? this.unitType,
      quantity: quantity ?? this.quantity,
      weightGrams: weightGrams ?? this.weightGrams,
      totalPrice: totalPrice ?? this.totalPrice,
      mode: mode ?? this.mode,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'productId': productId,
        'name': name,
        'pricePerUnit': pricePerUnit,
        'unitType': unitType.value,
        'quantity': quantity,
        'weightGrams': weightGrams,
        'totalPrice': totalPrice,
        'mode': mode,
      };

  factory CartItemModel.fromJson(Map<String, Object?> json) {
    return CartItemModel(
      id: (json['id'] as String?) ?? '',
      productId: (json['productId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      pricePerUnit: _asDouble(json['pricePerUnit'] ?? json['pricePerKg']),
      unitType: UnitType.fromString(
        (json['unitType'] as String?) ?? (json['unit'] as String?),
      ),
      quantity: _asInt(json['quantity'], 1),
      weightGrams: _asInt(json['weightGrams']),
      totalPrice: _asDouble(json['totalPrice']),
      mode: (json['mode'] as String?) ?? 'weight',
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.invoiceNumber,
    required this.orderType,
    required this.date,
    required this.customer,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.paidAmount,
    this.change,
  });

  final String id;
  final String invoiceNumber;
  final OrderType orderType;
  final DateTime date;
  final CustomerModel customer;
  final List<CartItemModel> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final double? paidAmount;
  final double? change;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'invoiceNumber': invoiceNumber,
        'orderType': orderType.value,
        'date': date.toIso8601String(),
        'customer': customer.toJson(),
        'items': items.map((CartItemModel e) => e.toJson()).toList(),
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'total': total,
        'paidAmount': paidAmount,
        'change': change,
      };

  factory OrderModel.fromJson(Map<String, Object?> json) {
    final rawCustomer = json['customer'];
    final customer = rawCustomer is Map<String, Object?>
        ? CustomerModel.fromJson(rawCustomer)
        : rawCustomer is Map
            ? CustomerModel.fromJson(Map<String, Object?>.from(rawCustomer))
            : const CustomerModel.empty();

    final rawItems = json['items'];
    final items = <CartItemModel>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map<String, Object?>) {
          items.add(CartItemModel.fromJson(entry));
        } else if (entry is Map) {
          items.add(CartItemModel.fromJson(Map<String, Object?>.from(entry)));
        }
      }
    }

    return OrderModel(
      id: (json['id'] as String?) ?? '',
      invoiceNumber: AppFormatters.cleanInvoiceNumber(
        (json['invoiceNumber'] as String?) ?? '1001',
      ),
      orderType: OrderType.fromString(json['orderType'] as String?),
      date: DateTime.tryParse((json['date'] as String?) ?? '') ?? DateTime.now(),
      customer: customer,
      items: items,
      subtotal: _asDouble(json['subtotal']),
      deliveryFee: _asDouble(json['deliveryFee']),
      total: _asDouble(json['total']),
      paidAmount: _asNullableDouble(json['paidAmount']),
      change: _asNullableDouble(json['change']),
    );
  }
}

class AppSettingsModel {
  const AppSettingsModel({
    this.shopName = '',
    this.shopPhone = '',
    this.footerText = '',
    this.paperWidth = 58,
    this.printMode = PrintMode.raster,
  });

  const AppSettingsModel.defaults()
      : shopName = '',
        shopPhone = '',
        footerText = '',
        paperWidth = 58,
        printMode = PrintMode.raster;

  final String shopName;
  final String shopPhone;
  final String footerText;
  final int paperWidth;
  final PrintMode printMode;

  AppSettingsModel copyWith({
    String? shopName,
    String? shopPhone,
    String? footerText,
    int? paperWidth,
    PrintMode? printMode,
  }) {
    return AppSettingsModel(
      shopName: shopName ?? this.shopName,
      shopPhone: shopPhone ?? this.shopPhone,
      footerText: footerText ?? this.footerText,
      paperWidth: paperWidth ?? this.paperWidth,
      printMode: printMode ?? this.printMode,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'shopName': shopName,
        'shopPhone': shopPhone,
        'footerText': footerText,
        'paperWidth': paperWidth,
        'printMode': printMode.value,
      };

  factory AppSettingsModel.fromJson(Map<String, Object?> json) {
    final width = _asInt(json['paperWidth'], 58);
    return AppSettingsModel(
      shopName: (json['shopName'] as String?) ?? '',
      shopPhone: (json['shopPhone'] as String?) ?? '',
      footerText: (json['footerText'] as String?) ?? '',
      paperWidth: width == 80 ? 80 : 58,
      printMode: PrintMode.fromString(json['printMode'] as String?),
    );
  }
}

class PosStateSnapshot {
  const PosStateSnapshot({
    required this.categories,
    required this.products,
    required this.customers,
    required this.orders,
    required this.settings,
  });

  const PosStateSnapshot.empty()
      : categories = const <CategoryModel>[],
        products = const <ProductModel>[],
        customers = const <CustomerModel>[],
        orders = const <OrderModel>[],
        settings = const AppSettingsModel.defaults();

  final List<CategoryModel> categories;
  final List<ProductModel> products;
  final List<CustomerModel> customers;
  final List<OrderModel> orders;
  final AppSettingsModel settings;

  Map<String, Object?> toJson() => <String, Object?>{
        'categories': categories.map((CategoryModel e) => e.toJson()).toList(),
        'products': products.map((ProductModel e) => e.toJson()).toList(),
        'customers': customers.map((CustomerModel e) => e.toJson()).toList(),
        'orders': orders.map((OrderModel e) => e.toJson()).toList(),
        'settings': settings.toJson(),
      };

  factory PosStateSnapshot.fromJson(Map<String, Object?> json) {
    List<T> parseList<T>(
      Object? raw,
      T Function(Map<String, Object?>) mapper,
    ) {
      final result = <T>[];
      if (raw is List) {
        for (final entry in raw) {
          if (entry is Map<String, Object?>) {
            result.add(mapper(entry));
          } else if (entry is Map) {
            result.add(mapper(Map<String, Object?>.from(entry)));
          }
        }
      }
      return result;
    }

    final rawSettings = json['settings'];
    final settings = rawSettings is Map<String, Object?>
        ? AppSettingsModel.fromJson(rawSettings)
        : rawSettings is Map
            ? AppSettingsModel.fromJson(Map<String, Object?>.from(rawSettings))
            : const AppSettingsModel.defaults();

    return PosStateSnapshot(
      categories: parseList<CategoryModel>(
        json['categories'],
        CategoryModel.fromJson,
      ),
      products: parseList<ProductModel>(
        json['products'],
        ProductModel.fromJson,
      ),
      customers: parseList<CustomerModel>(
        json['customers'],
        CustomerModel.fromJson,
      ),
      orders: parseList<OrderModel>(
        json['orders'],
        OrderModel.fromJson,
      ),
      settings: settings,
    );
  }
}
