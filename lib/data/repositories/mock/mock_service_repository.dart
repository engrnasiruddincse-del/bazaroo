import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_services.dart';
import '../../models/service.dart';
import '../interfaces/service_repository.dart';

class MockServiceRepository implements ServiceRepository {
  MockServiceRepository(this._storage);
  final LocalStorage _storage;

  List<T> _read<T>(String key, T Function(Map<String, dynamic>) parse,
      List<T> Function() seed) {
    final raw = _storage.getJson(key);
    if (raw is! List) return seed();
    return raw
        .map((e) => parse(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  List<Business> _mine() =>
      _read(LocalStorage.kMyBusinesses, Business.fromJson, () => []);

  Future<void> _saveMine(List<Business> list) => _storage.setJson(
      LocalStorage.kMyBusinesses, list.map((b) => b.toJson()).toList());

  List<Booking> _bookings() =>
      _read(LocalStorage.kBookings, Booking.fromJson, seedBookings);

  Future<void> _saveBookings(List<Booking> list) => _storage.setJson(
      LocalStorage.kBookings, list.map((b) => b.toJson()).toList());

  @override
  Future<List<ServiceCategory>> fetchCategories() async =>
      mockServiceCategories;

  @override
  Future<List<Business>> fetchBusinesses() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [..._mine(), ...mockBusinesses];
  }

  @override
  Future<Business> addBusiness(Business business) async {
    await Future.delayed(const Duration(milliseconds: 500));
    await _saveMine([business, ..._mine()]);
    // One sample request, so the owner's side can be tried without a backend.
    await _saveBookings([demoIncomingBooking(business), ..._bookings()]);
    return business;
  }

  @override
  Future<Business> updateBusiness(Business business) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final list = _mine();
    final i = list.indexWhere((b) => b.id == business.id);
    if (i < 0) throw const AppFailure('শুধু নিজের ব্যবসা বদলানো যায়।');
    list[i] = business;
    await _saveMine(list);
    return business;
  }

  @override
  Future<void> deleteBusiness(String id) async {
    await Future.delayed(const Duration(milliseconds: 350));
    await _saveMine(_mine()..removeWhere((b) => b.id == id));
  }

  @override
  Future<List<Booking>> fetchBookings() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _bookings()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Booking> createBooking(Booking booking) async {
    await Future.delayed(const Duration(milliseconds: 600));
    await _saveBookings([booking, ..._bookings()]);
    return booking;
  }

  @override
  Future<Booking> updateBooking(Booking booking) async {
    final list = _bookings();
    final i = list.indexWhere((b) => b.id == booking.id);
    if (i < 0) throw const AppFailure('বুকিংটি খুঁজে পাওয়া যায়নি।');
    list[i] = booking;
    await _saveBookings(list);
    return booking;
  }
}
