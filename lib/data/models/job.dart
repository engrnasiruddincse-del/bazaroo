import 'package:latlong2/latlong.dart';

import '../../core/constants/commission.dart';
import 'spot.dart';

enum JobKind { delivery, trip }

enum JobStatus { open, accepted, started, done, cancelled }

extension JobStatusX on JobStatus {
  bool get isActive =>
      this == JobStatus.accepted || this == JobStatus.started;

  JobStatus? get next => switch (this) {
        JobStatus.open => JobStatus.accepted,
        JobStatus.accepted => JobStatus.started,
        JobStatus.started => JobStatus.done,
        _ => null,
      };

  /// Progress over three steps; -1 while nobody has taken the job.
  int get step => switch (this) {
        JobStatus.accepted => 0,
        JobStatus.started => 1,
        JobStatus.done => 2,
        _ => -1,
      };
}

/// Who does a job, as the customer sees them.
typedef JobWorker = ({
  String id,
  String name,
  String phone,
  String plate,
  String photo,
  double? rating,
});

/// Work a rider or driver can take: carrying an order, or a trip.
class Job {
  const Job({
    required this.id,
    required this.kind,
    required this.title,
    required this.pickup,
    required this.dropoff,
    required this.price,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.createdAt,
    this.status = JobStatus.open,
    this.orderId,
    this.vehicleId,
    this.sellerId,
    this.sellerName = '',
    this.sellerPhone = '',
    this.goodsPrice = 0,
    this.km,
    this.scheduledAt,
    this.note = '',
    this.workerId,
    this.workerName = '',
    this.workerPhone = '',
    this.workerPlate = '',
    this.workerPhoto = '',
    this.workerRating,
    this.doneAt,
    this.pickupAt,
    this.dropoffAt,
    this.startCode = '',
    this.rating,
    this.review = '',
    this.cancelReason = '',
  });

  final String id;
  final JobKind kind;

  /// Product with quantity, or the vehicle.
  final String title;
  final String pickup;
  final String dropoff;

  /// Delivery charge or fare.
  final double price;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final DateTime createdAt;
  final JobStatus status;

  /// Delivery only.
  final String? orderId;
  final String? sellerId;
  final String sellerName;
  final String sellerPhone;

  /// Cash collected for the seller, on top of [price].
  final double goodsPrice;

  /// Trip only.
  final String? vehicleId;
  final double? km;

  /// Null means right away.
  final DateTime? scheduledAt;
  final String note;

  final String? workerId;
  final String workerName;
  final String workerPhone;
  final String workerPlate;
  final String workerPhoto;

  /// Average from earlier customers; null for someone new.
  final double? workerRating;
  final DateTime? doneAt;

  /// Exact points, when known.
  final LatLng? pickupAt;
  final LatLng? dropoffAt;

  /// Trip only: the passenger tells it to the driver, so the right person gets
  /// into the right vehicle. A backend must check it and never send it to the
  /// driver's phone.
  final String startCode;

  /// Stars the customer gave, 1 to 5.
  final int? rating;
  final String review;
  final String cancelReason;

  bool get isDelivery => kind == JobKind.delivery;
  PaidWork get work => isDelivery ? PaidWork.delivery : PaidWork.trip;
  double get commission => work.commissionOn(price);
  double get earnings => work.earningsOn(price);

  Job copyWith({
    JobStatus? status,
    DateTime? doneAt,
    int? rating,
    String? review,
    String? cancelReason,
  }) =>
      _with(
        status: status ?? this.status,
        doneAt: doneAt ?? this.doneAt,
        rating: rating ?? this.rating,
        review: review ?? this.review,
        cancelReason: cancelReason ?? this.cancelReason,
        worker: worker,
      );

  JobWorker? get worker => workerId == null
      ? null
      : (
          id: workerId!,
          name: workerName,
          phone: workerPhone,
          plate: workerPlate,
          photo: workerPhoto,
          rating: workerRating,
        );

  Job takenBy(JobWorker worker) =>
      _with(status: JobStatus.accepted, worker: worker);

  /// Back on the list for someone else.
  Job released() => _with(status: JobStatus.open);

  Job _with({
    required JobStatus status,
    JobWorker? worker,
    DateTime? doneAt,
    int? rating,
    String review = '',
    String cancelReason = '',
  }) =>
      Job(
        id: id,
        kind: kind,
        title: title,
        pickup: pickup,
        dropoff: dropoff,
        price: price,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        createdAt: createdAt,
        orderId: orderId,
        vehicleId: vehicleId,
        sellerId: sellerId,
        sellerName: sellerName,
        sellerPhone: sellerPhone,
        goodsPrice: goodsPrice,
        km: km,
        scheduledAt: scheduledAt,
        note: note,
        pickupAt: pickupAt,
        dropoffAt: dropoffAt,
        startCode: startCode,
        status: status,
        workerId: worker?.id,
        workerName: worker?.name ?? '',
        workerPhone: worker?.phone ?? '',
        workerPlate: worker?.plate ?? '',
        workerPhoto: worker?.photo ?? '',
        workerRating: worker?.rating,
        doneAt: doneAt,
        rating: rating,
        review: review,
        cancelReason: cancelReason,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'pickup': pickup,
        'dropoff': dropoff,
        'price': price,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'orderId': orderId,
        'vehicleId': vehicleId,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerPhone': sellerPhone,
        'goodsPrice': goodsPrice,
        'km': km,
        'scheduledAt': scheduledAt?.toIso8601String(),
        'note': note,
        'workerId': workerId,
        'workerName': workerName,
        'workerPhone': workerPhone,
        'workerPlate': workerPlate,
        'workerPhoto': workerPhoto,
        'workerRating': workerRating,
        'doneAt': doneAt?.toIso8601String(),
        'pickupAt': pickupAt?.toJson(),
        'dropoffAt': dropoffAt?.toJson(),
        'startCode': startCode,
        'rating': rating,
        'review': review,
        'cancelReason': cancelReason,
      };

  factory Job.fromJson(Map<String, dynamic> j) {
    DateTime? date(String key) =>
        j[key] == null ? null : DateTime.parse(j[key] as String);
    return Job(
      id: j['id'] as String,
      kind: JobKind.values.byName(j['kind'] as String),
      title: j['title'] as String,
      pickup: j['pickup'] as String,
      dropoff: j['dropoff'] as String,
      price: (j['price'] as num).toDouble(),
      customerId: j['customerId'] as String,
      customerName: j['customerName'] as String,
      customerPhone: j['customerPhone'] as String? ?? '',
      createdAt: DateTime.parse(j['createdAt'] as String),
      status: JobStatus.values.byName(j['status'] as String),
      orderId: j['orderId'] as String?,
      vehicleId: j['vehicleId'] as String?,
      sellerId: j['sellerId'] as String?,
      sellerName: j['sellerName'] as String? ?? '',
      sellerPhone: j['sellerPhone'] as String? ?? '',
      goodsPrice: (j['goodsPrice'] as num?)?.toDouble() ?? 0,
      km: (j['km'] as num?)?.toDouble(),
      scheduledAt: date('scheduledAt'),
      note: j['note'] as String? ?? '',
      workerId: j['workerId'] as String?,
      workerName: j['workerName'] as String? ?? '',
      workerPhone: j['workerPhone'] as String? ?? '',
      workerPlate: j['workerPlate'] as String? ?? '',
      workerPhoto: j['workerPhoto'] as String? ?? '',
      workerRating: (j['workerRating'] as num?)?.toDouble(),
      doneAt: date('doneAt'),
      pickupAt: pointFromJson(j['pickupAt']),
      dropoffAt: pointFromJson(j['dropoffAt']),
      startCode: j['startCode'] as String? ?? '',
      rating: j['rating'] as int?,
      review: j['review'] as String? ?? '',
      cancelReason: j['cancelReason'] as String? ?? '',
    );
  }
}
