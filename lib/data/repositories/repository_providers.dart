import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/services/location_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/storage/session_store.dart';
import 'interfaces/auth_repository.dart';
import 'interfaces/catalog_repository.dart';
import 'interfaces/chat_repository.dart';
import 'interfaces/community_repository.dart';
import 'interfaces/favorites_repository.dart';
import 'interfaces/job_repository.dart';
import 'interfaces/notification_repository.dart';
import 'interfaces/order_repository.dart';
import 'interfaces/product_repository.dart';
import 'interfaces/safety_repository.dart';
import 'interfaces/service_repository.dart';
import 'location_repository.dart';
import 'mock/demo_auth_repository.dart';
import 'mock/mock_catalog_repository.dart';
import 'mock/mock_chat_repository.dart';
import 'mock/mock_community_repository.dart';
import 'mock/mock_job_repository.dart';
import 'mock/mock_misc_repositories.dart';
import 'mock/mock_order_repository.dart';
import 'mock/mock_product_repository.dart';
import 'mock/mock_service_repository.dart';

/// Dependency wiring. To integrate the Django REST backend, return API
/// implementations here when `config.useMockData` is false – no UI changes
/// are needed.

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

final localStorageProvider = Provider<LocalStorage>(
  (ref) => LocalStorage(ref.watch(sharedPreferencesProvider)),
);

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepository(
    ref.watch(locationServiceProvider),
    ref.watch(localStorageProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => DemoAuthRepository(
    ref.watch(localStorageProvider),
    ref.watch(sessionStoreProvider),
  ),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => MockProductRepository(ref.watch(localStorageProvider)),
);

final categoryRepositoryProvider =
    Provider<CategoryRepository>((ref) => MockCategoryRepository());

final sellerRepositoryProvider =
    Provider<SellerRepository>((ref) => MockSellerRepository());

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => MockOrderRepository(ref.watch(localStorageProvider)),
);

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final repo = MockChatRepository(ref.watch(localStorageProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => MockNotificationRepository(ref.watch(localStorageProvider)),
);

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => LocalFavoritesRepository(ref.watch(localStorageProvider)),
);

final serviceRepositoryProvider = Provider<ServiceRepository>(
  (ref) => MockServiceRepository(ref.watch(localStorageProvider)),
);

final jobRepositoryProvider = Provider<JobRepository>(
  (ref) => MockJobRepository(ref.watch(localStorageProvider)),
);

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => MockCommunityRepository(ref.watch(localStorageProvider)),
);

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => MockVerificationRepository(ref.watch(localStorageProvider)),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => MockReportRepository(ref.watch(localStorageProvider)),
);
