import '../../core/constants/app_constants.dart';
import '../models/app_notification.dart';
import '../models/chat.dart';
import '../models/order.dart';
import 'mock_images.dart';

const _me = AppConstants.currentUserId;

DateTime _h(int hours) => DateTime.now().subtract(Duration(hours: hours));

List<OrderEvent> _hist(List<OrderStatus> statuses, int startHoursAgo) {
  final step = statuses.length <= 1 ? 0 : startHoursAgo ~/ statuses.length;
  return [
    for (var i = 0; i < statuses.length; i++)
      OrderEvent(statuses[i], _h(startHoursAgo - i * step)),
  ];
}

Order _o(
  String id,
  String productId,
  String name,
  String image,
  String unit,
  double qty,
  double price, {
  required String buyerId,
  required String buyerName,
  required String sellerId,
  required String sellerName,
  required List<OrderStatus> flow,
  required int hoursAgo,
  double fee = 60,
  String address = 'বাড়ি ১২, রোড ৪, মিরপুর-১০, ঢাকা',
}) =>
    Order(
      id: id,
      productId: productId,
      productName: name,
      productImage: image,
      unit: unit,
      quantity: qty,
      unitPrice: price,
      buyerId: buyerId,
      buyerName: buyerName,
      buyerPhone: '01700000000',
      sellerId: sellerId,
      sellerName: sellerName,
      status: flow.last,
      createdAt: _h(hoursAgo),
      history: _hist(flow, hoursAgo),
      deliveryAddress: address,
      deliveryFee: fee,
    );

/// Seed orders: purchases by the demo user and sales of the demo user's
/// products. Written to local storage on first launch.
List<Order> seedOrders() => [
      // আমার কেনাকাটা
      _o('o1001', 'p12', 'চাঁদপুরের পদ্মার ইলিশ (১ কেজি সাইজ)', Img.fish, 'কেজি', 2, 1650,
          buyerId: _me, buyerName: 'আপনি', sellerId: 's4', sellerName: 'পদ্মা মৎস্য ভান্ডার',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.readyForPickup, OrderStatus.shipped],
          hoursAgo: 30, fee: 120),
      _o('o1002', 'p7', 'রাজশাহীর হিমসাগর আম', Img.mango, 'কেজি', 10, 140,
          buyerId: _me, buyerName: 'আপনি', sellerId: 's5', sellerName: 'আমের রাজ্য রাজশাহী',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.readyForPickup, OrderStatus.shipped, OrderStatus.delivered],
          hoursAgo: 240, fee: 150),
      _o('o1003', 'p16', 'দেশি মুরগি (জ্যান্ত)', Img.hen, 'পিস', 2, 650,
          buyerId: _me, buyerName: 'আপনি', sellerId: 's3', sellerName: 'করিম পোল্ট্রি ফার্ম',
          flow: [OrderStatus.pending], hoursAgo: 3),
      _o('o1004', 'p30', 'নকশি পিঠা ও ভাপা পিঠা', Img.pitha, 'পিস', 20, 25,
          buyerId: _me, buyerName: 'আপনি', sellerId: 's2', sellerName: 'ফাতেমা বেগম',
          flow: [OrderStatus.pending, OrderStatus.confirmed], hoursAgo: 12, fee: 40),
      _o('o1005', 'p35', 'স্মার্টফোন (ব্যবহৃত, ভালো অবস্থা)', Img.phone, 'পিস', 1, 9500,
          buyerId: _me, buyerName: 'আপনি', sellerId: 's9', sellerName: 'মিরপুর টেক শপ',
          flow: [OrderStatus.pending, OrderStatus.cancelled], hoursAgo: 120, fee: 0),

      // আমার বিক্রয়
      _o('o2001', 'p5', 'মিষ্টি কুমড়া', Img.pumpkin, 'কেজি', 8, 40,
          buyerId: 'b1', buyerName: 'নাসরিন আক্তার', sellerId: _me, sellerName: 'আপনার দোকান',
          flow: [OrderStatus.pending], hoursAgo: 2, address: 'শ্যামলী, মোহাম্মদপুর, ঢাকা'),
      _o('o2002', 'p19', 'ফার্মের লাল ডিম', Img.eggs, 'ডজন', 5, 150,
          buyerId: 'b2', buyerName: 'মাহবুব হাসান', sellerId: _me, sellerName: 'আপনার দোকান',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing], hoursAgo: 20,
          address: 'পল্লবী, মিরপুর, ঢাকা'),
      _o('o2003', 'p11', 'থাই পেয়ারা', Img.guava, 'কেজি', 4, 90,
          buyerId: 'b3', buyerName: 'শাহানা পারভীন', sellerId: _me, sellerName: 'আপনার দোকান',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.readyForPickup, OrderStatus.shipped, OrderStatus.delivered],
          hoursAgo: 96, address: 'কাজীপাড়া, মিরপুর, ঢাকা'),
      _o('o2004', 'p39', 'বাঁশ ও বেতের ঝুড়ি', Img.basket, 'পিস', 3, 450,
          buyerId: 'b4', buyerName: 'জাহিদ হোসেন', sellerId: _me, sellerName: 'আপনার দোকান',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.readyForPickup, OrderStatus.shipped, OrderStatus.delivered],
          hoursAgo: 170, fee: 80, address: 'ধানমন্ডি ২৭, ঢাকা'),
      _o('o2005', 'p19', 'ফার্মের লাল ডিম', Img.eggs, 'ডজন', 2, 150,
          buyerId: 'b5', buyerName: 'তানিয়া রহমান', sellerId: _me, sellerName: 'আপনার দোকান',
          flow: [OrderStatus.pending, OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.readyForPickup, OrderStatus.shipped, OrderStatus.delivered],
          hoursAgo: 60, address: 'মিরপুর-২, ঢাকা'),
    ];

ChatMessage _m(String conv, String id, String sender, String text, int minutesAgo,
        {MessageType type = MessageType.text, String? productId}) =>
    ChatMessage(
      id: id,
      conversationId: conv,
      senderId: sender,
      text: text,
      sentAt: DateTime.now().subtract(Duration(minutes: minutesAgo)),
      type: type,
      productId: productId,
    );

List<Conversation> seedConversations() => [
      Conversation(
        id: 'c1', otherUserId: 's4', otherName: 'পদ্মা মৎস্য ভান্ডার',
        otherAvatar: Img.avatar(60), productId: 'p12', unreadCount: 2,
        messages: [
          _m('c1', 'm1', _me, '', 180, type: MessageType.product, productId: 'p12'),
          _m('c1', 'm2', _me, 'আসসালামু আলাইকুম, ইলিশ কি আজ পাঠাতে পারবেন?', 178),
          _m('c1', 'm3', 's4', 'ওয়ালাইকুম আসসালাম। জি, বিকালের মধ্যে কুরিয়ারে দিয়ে দেব।', 120),
          _m('c1', 'm4', 's4', 'বরফ দিয়ে ভালোভাবে প্যাক করা হবে, চিন্তা করবেন না।', 118),
        ],
      ),
      Conversation(
        id: 'c2', otherUserId: 's2', otherName: 'ফাতেমা বেগম',
        otherAvatar: Img.avatar(45), productId: 'p30',
        messages: [
          _m('c2', 'm5', _me, 'শুক্রবার সকালে ২০টা পিঠা লাগবে।', 1500),
          _m('c2', 'm6', 's2', 'ঠিক আছে আপা, সকাল ৯টার মধ্যে রেডি থাকবে।', 1440),
        ],
      ),
      Conversation(
        id: 'c3', otherUserId: 'b1', otherName: 'নাসরিন আক্তার',
        otherAvatar: Img.avatar(44), productId: 'p5', unreadCount: 1,
        messages: [
          _m('c3', 'm7', 'b1', 'মিষ্টি কুমড়া কি এখনো আছে? ৮ কেজি নিতে চাই।', 45),
        ],
      ),
    ];

List<AppNotification> seedNotifications() => [
      AppNotification(id: 'n1', title: 'অর্ডার নিশ্চিত', body: 'আপনার অর্ডার নিশ্চিত হয়েছে। নকশি পিঠা শীঘ্রই প্রস্তুত হবে।',
          type: NotificationType.order, createdAt: _h(1), route: '/order/o1004'),
      AppNotification(id: 'n2', title: 'নতুন বার্তা', body: 'নতুন একটি বার্তা এসেছে। পদ্মা মৎস্য ভান্ডার আপনাকে লিখেছে।',
          type: NotificationType.message, createdAt: _h(2), route: '/chat/c1'),
      AppNotification(id: 'n3', title: 'ক্রেতা আগ্রহী', body: 'আপনার পণ্যের বিষয়ে একজন ক্রেতা আগ্রহী। মিষ্টি কুমড়া নিয়ে জানতে চেয়েছেন।',
          type: NotificationType.interest, createdAt: _h(3), route: '/chat/c3'),
      AppNotification(id: 'n4', title: 'নতুন অর্ডার', body: 'নাসরিন আক্তার ৮ কেজি মিষ্টি কুমড়া অর্ডার করেছেন।',
          type: NotificationType.order, createdAt: _h(4), route: '/order/o2001'),
      AppNotification(id: 'n5', title: 'পণ্য প্রকাশিত', body: 'আপনার পণ্য প্রকাশ করা হয়েছে। "থাই পেয়ারা" এখন সবাই দেখতে পাচ্ছে।',
          type: NotificationType.product, createdAt: _h(26), isRead: true, route: '/product/p11'),
      AppNotification(id: 'n6', title: 'স্বাগতম বাজারুতে!', body: 'আপনার এলাকার বাজার এখন হাতের মুঠোয়। প্রথম পণ্যটি আজই প্রকাশ করুন।',
          type: NotificationType.system, createdAt: _h(72), isRead: true),
    ];
