import '../../core/constants/commission.dart';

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
    this.doneAt,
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
  final DateTime? doneAt;

  bool get isDelivery => kind == JobKind.delivery;
  PaidWork get work => isDelivery ? PaidWork.delivery : PaidWork.trip;
  double get commission => work.commissionOn(price);
  double get earnings => work.earningsOn(price);

  Job copyWith({JobStatus? status, DateTime? doneAt}) => _with(
      status: status ?? this.status,
      doneAt: doneAt ?? this.doneAt,
      workerId: workerId,
      workerName: workerName,
      workerPhone: workerPhone);

  Job takenBy({required String id, required String name, required String phone}) =>
      _with(
          status: JobStatus.accepted,
          workerId: id,
          workerName: name,
          workerPhone: phone);

  /// Back on the list for someone else.
  Job released() => _with(status: JobStatus.open);

  Job _with({
    required JobStatus status,
    DateTime? doneAt,
    String? workerId,
    String workerName = '',
    String workerPhone = '',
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
        status: status,
        orderId: orderId,
        vehicleId: vehicleId,
        sellerId: sellerId,
        sellerName: sellerName,
        sellerPhone: sellerPhone,
        goodsPrice: goodsPrice,
        km: km,
        scheduledAt: scheduledAt,
        note: note,
        workerId: workerId,
        workerName: workerName,
        workerPhone: workerPhone,
        doneAt: doneAt,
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
        'doneAt': doneAt?.toIso8601String(),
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
      doneAt: date('doneAt'),
    );
  }
}
