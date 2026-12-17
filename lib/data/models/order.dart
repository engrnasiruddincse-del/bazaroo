import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'spot.dart';

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  readyForPickup,
  shipped,
  delivered,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.pending => 'অপেক্ষমাণ',
        OrderStatus.confirmed => 'নিশ্চিত হয়েছে',
        OrderStatus.preparing => 'প্রস্তুত হচ্ছে',
        OrderStatus.readyForPickup => 'প্রস্তুত',
        OrderStatus.shipped => 'পথে আছে',
        OrderStatus.delivered => 'ডেলিভারি সম্পন্ন',
        OrderStatus.cancelled => 'বাতিল হয়েছে',
      };

  Color get color => switch (this) {
        OrderStatus.pending => const Color(0xFFEA8A0C),
        OrderStatus.confirmed => const Color(0xFF2563EB),
        OrderStatus.preparing => const Color(0xFF7C3AED),
        OrderStatus.readyForPickup => const Color(0xFF0891B2),
        OrderStatus.shipped => const Color(0xFF0D9488),
        OrderStatus.delivered => const Color(0xFF16A34A),
        OrderStatus.cancelled => const Color(0xFFDC2626),
      };

  IconData get icon => switch (this) {
        OrderStatus.pending => Icons.hourglass_top_rounded,
        OrderStatus.confirmed => Icons.verified_rounded,
        OrderStatus.preparing => Icons.inventory_2_rounded,
        OrderStatus.readyForPickup => Icons.storefront_rounded,
        OrderStatus.shipped => Icons.local_shipping_rounded,
        OrderStatus.delivered => Icons.task_alt_rounded,
        OrderStatus.cancelled => Icons.cancel_rounded,
      };

  bool get isOpen =>
      this != OrderStatus.delivered && this != OrderStatus.cancelled;

  /// Buyer may cancel only before the seller starts preparing.
  bool get buyerCanCancel =>
      this == OrderStatus.pending || this == OrderStatus.confirmed;

  /// Position in the simple flow shown to people:
  /// 0 received, 1 ready, 2 done.
  int get step => switch (this) {
        OrderStatus.readyForPickup || OrderStatus.shipped => 1,
        OrderStatus.delivered => 2,
        _ => 0,
      };

  /// What the seller moves the order to next.
  OrderStatus? get next => switch (this) {
        OrderStatus.delivered || OrderStatus.cancelled => null,
        _ => step == 0 ? OrderStatus.readyForPickup : OrderStatus.delivered,
      };

  /// Seller's button for moving to [next].
  String get nextAction => step == 0 ? 'পণ্য প্রস্তুত' : 'বিক্রি সম্পন্ন';
}

class OrderEvent {
  const OrderEvent(this.status, this.at);
  final OrderStatus status;
  final DateTime at;

  Map<String, dynamic> toJson() =>
      {'status': status.name, 'at': at.toIso8601String()};
  factory OrderEvent.fromJson(Map<String, dynamic> j) => OrderEvent(
        OrderStatus.values.byName(j['status'] as String),
        DateTime.parse(j['at'] as String),
      );
}

/// One product in an order, with the price it was ordered at.
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.image,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final String name;
  final String image;
  final String unit;
  final double quantity;
  final double unitPrice;

  double get total => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'image': image,
        'unit': unit,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        productId: j['productId'] as String,
        name: j['name'] as String,
        image: j['image'] as String? ?? '',
        unit: j['unit'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        unitPrice: (j['unitPrice'] as num).toDouble(),
      );
}

class Order {
  const Order({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.sellerId,
    required this.sellerName,
    required this.status,
    required this.createdAt,
    required this.history,
    required this.deliveryAddress,
    this.deliveryFee = 0,
    this.deliveryAt,
    this.note = '',
    this.paymentMethod = 'ক্যাশ অন ডেলিভারি',
    this.moreItems = const [],
    this.rating,
    this.review = '',
    this.byCourier = false,
    this.vehicleId,
    this.courierSlip = '',
    this.stockTaken = false,
    this.cancelReason = '',
    this.cancelledBy = '',
  });

  final String id;
  final String productId;
  final String productName;
  final String productImage;
  final String unit;
  final double quantity;
  final double unitPrice;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String sellerId;
  final String sellerName;
  final OrderStatus status;
  final DateTime createdAt;
  final List<OrderEvent> history;
  final String deliveryAddress;
  final double deliveryFee;

  /// Exact delivery point, when the buyer showed it on the map.
  final LatLng? deliveryAt;
  final String note;
  final String paymentMethod;

  /// Other products of the same seller in this order, after the first one.
  final List<OrderItem> moreItems;

  /// The buyer's stars (1–5) and words, once the goods have arrived.
  final int? rating;
  final String review;

  /// Sent to another district; the buyer collects it at the courier's office.
  final bool byCourier;

  /// Vehicle for goods too heavy for a rider.
  final String? vehicleId;

  /// Courier company and slip number, once handed over.
  final String courierSlip;

  /// The goods left the seller's stock when this was ordered, so they go back
  /// if it is cancelled.
  final bool stockTaken;

  /// Why it was cancelled, and the id of who did it.
  final String cancelReason;
  final String cancelledBy;

  List<OrderItem> get items => [
        OrderItem(
          productId: productId,
          name: productName,
          image: productImage,
          unit: unit,
          quantity: quantity,
          unitPrice: unitPrice,
        ),
        ...moreItems,
      ];

  /// Otherwise the buyer collects the goods.
  bool get homeDelivery => deliveryFee > 0;

  double get subtotal => items.fold(0, (s, i) => s + i.total);
  double get total => subtotal + deliveryFee;

  /// Short human-readable code, e.g. BZ-1042.
  String get code => 'BZ-${id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0')}';

  Order copyWith({
    OrderStatus? status,
    List<OrderEvent>? history,
    int? rating,
    String? review,
    String? courierSlip,
    String? cancelReason,
    String? cancelledBy,
  }) =>
      Order(
        id: id,
        productId: productId,
        productName: productName,
        productImage: productImage,
        unit: unit,
        quantity: quantity,
        unitPrice: unitPrice,
        buyerId: buyerId,
        buyerName: buyerName,
        buyerPhone: buyerPhone,
        sellerId: sellerId,
        sellerName: sellerName,
        status: status ?? this.status,
        createdAt: createdAt,
        history: history ?? this.history,
        deliveryAddress: deliveryAddress,
        deliveryFee: deliveryFee,
        deliveryAt: deliveryAt,
        note: note,
        paymentMethod: paymentMethod,
        moreItems: moreItems,
        rating: rating ?? this.rating,
        review: review ?? this.review,
        byCourier: byCourier,
        vehicleId: vehicleId,
        courierSlip: courierSlip ?? this.courierSlip,
        stockTaken: stockTaken,
        cancelReason: cancelReason ?? this.cancelReason,
        cancelledBy: cancelledBy ?? this.cancelledBy,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productName': productName,
        'productImage': productImage,
        'unit': unit,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'buyerPhone': buyerPhone,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'history': history.map((e) => e.toJson()).toList(),
        'deliveryAddress': deliveryAddress,
        'deliveryFee': deliveryFee,
        'deliveryAt': deliveryAt?.toJson(),
        'note': note,
        'paymentMethod': paymentMethod,
        'moreItems': moreItems.map((i) => i.toJson()).toList(),
        'rating': rating,
        'review': review,
        'byCourier': byCourier,
        'vehicleId': vehicleId,
        'courierSlip': courierSlip,
        'stockTaken': stockTaken,
        'cancelReason': cancelReason,
        'cancelledBy': cancelledBy,
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        productId: j['productId'] as String,
        productName: j['productName'] as String,
        productImage: j['productImage'] as String? ?? '',
        unit: j['unit'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        unitPrice: (j['unitPrice'] as num).toDouble(),
        buyerId: j['buyerId'] as String,
        buyerName: j['buyerName'] as String,
        buyerPhone: j['buyerPhone'] as String? ?? '',
        sellerId: j['sellerId'] as String,
        sellerName: j['sellerName'] as String,
        status: OrderStatus.values.byName(j['status'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        history: (j['history'] as List)
            .map((e) => OrderEvent.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        deliveryAddress: j['deliveryAddress'] as String? ?? '',
        deliveryFee: (j['deliveryFee'] as num?)?.toDouble() ?? 0,
        deliveryAt: pointFromJson(j['deliveryAt']),
        note: j['note'] as String? ?? '',
        paymentMethod: j['paymentMethod'] as String? ?? 'ক্যাশ অন ডেলিভারি',
        moreItems: (j['moreItems'] as List? ?? const [])
            .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        rating: j['rating'] as int?,
        review: j['review'] as String? ?? '',
        byCourier: j['byCourier'] as bool? ?? false,
        vehicleId: j['vehicleId'] as String?,
        courierSlip: j['courierSlip'] as String? ?? '',
        stockTaken: j['stockTaken'] as bool? ?? false,
        cancelReason: j['cancelReason'] as String? ?? '',
        cancelledBy: j['cancelledBy'] as String? ?? '',
      );
}
