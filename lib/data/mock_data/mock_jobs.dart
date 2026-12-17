import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/utils/bn_format.dart';
import '../models/job.dart';

DateTime _ago(int minutes) =>
    DateTime.now().subtract(Duration(minutes: minutes));

String _plate(String? vehicleId, int driver) {
  if (Pricing.noPlate.contains(vehicleId)) return '';
  final (letter, series) = switch (vehicleId) {
    'ridecng' => ('থ', 11),
    'rentcar' => ('গ', 21),
    'truck' => ('ট', 16),
    _ => ('হ', 35),
  };
  return 'ঢাকা মেট্রো-$letter ${Bn.digits(series + driver)}-${Bn.digits(const [1234, 5678, 9012][driver])}';
}

JobWorker _driver(String? vehicleId, int i) {
  final (id, name, rating) = const [
    ('demo_rider', 'সাকিব হাসান', 4.8),
    ('demo_driver2', 'আব্দুল করিম', 4.5),
    ('demo_driver3', 'রফিক মিয়া', 4.9),
  ][i];
  return (
    id: id,
    name: name,
    phone: '01700000000',
    plate: _plate(vehicleId, i),
    photo: '',
    rating: rating,
  );
}

/// The made-up worker who takes the demo user's own requests.
JobWorker demoWorkerFor(Job job) => _driver(job.vehicleId, 0);

/// Made-up drivers answering the demo user's trip. A fair price is accepted by
/// one of them; a low one only brings higher prices.
List<FareOffer> demoOffersFor(Job job) {
  final suggested = job.suggested!;
  final range = Pricing.fareRange(suggested);
  double price(double v) =>
      ((v / range.step).round() * range.step).clamp(range.low, range.high);
  final fair = job.price >= suggested * Pricing.lowOffer;
  return [
    FareOffer(
        worker: _driver(job.vehicleId, 0),
        price: fair ? job.price : price(suggested),
        minutes: 7),
    FareOffer(
        worker: _driver(job.vehicleId, 1),
        price: math.max(job.price, price(suggested * 1.05)),
        minutes: 4),
    FareOffer(
        worker: _driver(job.vehicleId, 2),
        price: math.max(job.price, price(suggested * 1.15)),
        minutes: 2),
  ];
}

Job _delivery(String id, String title, double goods, String from, String seller,
        String to, String customer, int minutes, LatLng at, LatLng toAt) =>
    Job(
      id: id,
      kind: JobKind.delivery,
      title: title,
      pickup: from,
      dropoff: to,
      price: 80,
      goodsPrice: goods,
      customerId: 'demo_$id',
      customerName: customer,
      customerPhone: '01700000000',
      sellerId: 'demo_seller_$id',
      sellerName: seller,
      sellerPhone: '01700000000',
      orderId: 'demo_$id',
      createdAt: _ago(minutes),
      pickupAt: at,
      dropoffAt: toAt,
    );

Job _trip(String id, String vehicle, String title, double price,
        double suggested, double km,
        String from, String to, String customer, int minutes, LatLng at, LatLng toAt) =>
    Job(
      id: id,
      kind: JobKind.trip,
      vehicleId: vehicle,
      title: title,
      pickup: from,
      dropoff: to,
      price: price,
      suggested: suggested,
      km: km,
      customerId: 'demo_$id',
      customerName: customer,
      customerPhone: '01700000000',
      createdAt: _ago(minutes),
      startCode: '1234',
      pickupAt: at,
      dropoffAt: toAt,
    );

/// Sample work for riders and drivers, and a rider for seed order o1001.
List<Job> seedJobs() => [
      _delivery('j1', 'দেশি ডিম × ২ ডজন', 300, 'মিরপুর-১ কাঁচাবাজার',
          'রহিম স্টোর', 'বাড়ি ৭, রোড ২, মিরপুর-১০', 'নাসরিন আক্তার', 6,
          const LatLng(23.7956, 90.3537), const LatLng(23.8069, 90.3687)),
      _delivery('j2', 'গরুর দুধ × ৩ লিটার', 270, 'পল্লবী, মিরপুর-১২',
          'হাসান ডেইরি', 'শেওড়াপাড়া, মিরপুর', 'মাহবুব হাসান', 14,
          const LatLng(23.825, 90.365), const LatLng(23.7903, 90.3756)),
      _delivery('j3', 'টমেটো × ৫ কেজি', 250, 'কারওয়ান বাজার', 'সবুজ আড়ত',
          'ফার্মগেট, ঢাকা', 'তানিয়া রহমান', 25,
          const LatLng(23.751, 90.393), const LatLng(23.7575, 90.39)),
      _trip('j4', 'ride', 'বাইক রাইড', 100, 110, 5, 'মিরপুর-১০', 'ধানমন্ডি ২৭',
          'ইমরান খান', 4,
          const LatLng(23.8069, 90.3687), const LatLng(23.7561, 90.3747)),
      _trip('j5', 'ridecng', 'সিএনজি', 220, 220, 7.5, 'মোহাম্মদপুর',
          'কমলাপুর স্টেশন', 'সালমা খাতুন', 9,
          const LatLng(23.7658, 90.3584), const LatLng(23.7319, 90.4262)),
      _trip('j6', 'van', 'ভ্যান', 180, 180, 5, 'আমিনবাজার', 'মিরপুর-১',
          'জামাল উদ্দিন', 18,
          const LatLng(23.783, 90.329), const LatLng(23.7956, 90.3537)),
      _trip('j10', 'easybike', 'অটো (ইজিবাইক)', 60, 70, 4, 'শেরপুর বাজার',
          'গাড়ীদহ', 'রহিমা বেগম', 12,
          const LatLng(24.6667, 89.4167), const LatLng(24.699, 89.405)),
      _trip('j11', 'nosimon', 'নসিমন ও করিমন', 450, 500, 10, 'মহাস্থান হাট',
          'বগুড়া সদর', 'কৃষক আলী হোসেন', 30,
          const LatLng(24.957, 89.343), const LatLng(24.8481, 89.373)),
      _trip('j7', 'truck', 'ট্রাক ও পিকআপ', 2200, 2300, 30, 'সাভার', 'গাবতলী',
          'বগুড়া সবজি ঘর', 40,
          const LatLng(23.848, 90.2577), const LatLng(23.7837, 90.3443)),
      _trip('j8', 'rentcar', 'গাড়ি ভাড়া', 1550, 1550, 30, 'উত্তরা', 'নারায়ণগঞ্জ',
          'শফিকুল ইসলাম', 55,
          const LatLng(23.8759, 90.3795), const LatLng(23.6238, 90.5)),
      Job(
        id: 'j9',
        kind: JobKind.delivery,
        title: 'চাঁদপুরের পদ্মার ইলিশ (১ কেজি সাইজ) × ২ কেজি',
        pickup: 'পদ্মা মৎস্য ভান্ডার',
        dropoff: 'বাড়ি ১২, রোড ৪, মিরপুর-১০, ঢাকা',
        price: 120,
        goodsPrice: 3300,
        orderId: 'o1001',
        customerId: AppConstants.currentUserId,
        customerName: 'আপনি',
        customerPhone: '',
        sellerId: 's4',
        sellerName: 'পদ্মা মৎস্য ভান্ডার',
        createdAt: _ago(300),
        status: JobStatus.started,
        workerId: 'demo_rider',
        workerName: 'সাকিব হাসান',
        workerPhone: '01700000000',
        workerPlate: 'ঢাকা মেট্রো-হ ৩৫-১২৩৪',
        workerRating: 4.8,
      ),
    ];
