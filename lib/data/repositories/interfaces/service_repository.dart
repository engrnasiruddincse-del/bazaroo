import '../../models/service.dart';

abstract class ServiceRepository {
  Future<List<ServiceCategory>> fetchCategories();
  Future<List<Business>> fetchBusinesses();
  Future<Business> addBusiness(Business business);

  /// Only the owner may change or delete a business.
  Future<Business> updateBusiness(Business business);
  Future<void> deleteBusiness(String id);

  /// Bookings where the current user is the customer or the business owner.
  Future<List<Booking>> fetchBookings();
  Future<Booking> createBooking(Booking booking);
  Future<Booking> updateBooking(Booking booking);
}
