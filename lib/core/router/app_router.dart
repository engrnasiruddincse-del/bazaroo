import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/post.dart';
import '../../data/repositories/interfaces/auth_repository.dart';
import '../../features/authentication/auth_controller.dart';
import '../../features/authentication/screens/change_password_screen.dart';
import '../../features/authentication/screens/delete_account_screen.dart';
import '../../features/legal/legal_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/otp_screen.dart';
import '../../features/authentication/screens/phone_entry_screen.dart';
import '../../features/authentication/screens/profile_setup_screen.dart';
import '../../features/authentication/screens/set_password_screen.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/chat/screens/chat_list_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/community/community_screen.dart';
import '../../features/community/new_post_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/location/screens/location_permission_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/orders/screens/order_details_screen.dart';
import '../../features/orders/screens/orders_screen.dart';
import '../../features/prices/prices_screen.dart';
import '../../features/products/screens/product_details_screen.dart';
import '../../features/products/screens/product_list_screen.dart';
import '../../features/products/screens/seller_profile_screen.dart';
import '../../features/products/screens/sellers_list_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/help_screen.dart';
import '../../features/profile/screens/my_products_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/sell/new_product_screen.dart';
import '../../features/sell/edit_product_screen.dart';
import '../../features/seller_dashboard/seller_dashboard_screen.dart';
import '../../features/seller_mode/family_helpers.dart';
import '../../features/seller_mode/nearby_buyers_screen.dart';
import '../../features/services/screens/add_business_screen.dart';
import '../../features/services/screens/my_businesses_screen.dart';
import '../../features/services/screens/bookings_screen.dart';
import '../../features/services/screens/business_screen.dart';
import '../../features/services/screens/services_screen.dart';
import '../../features/services/screens/transport_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/verify/verify_screen.dart';
import '../../features/weather/weather_screen.dart';
import '../../features/work/earnings_screen.dart';
import '../../features/work/trip_screens.dart';
import '../../features/work/work_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Routes reachable without signing in.
const _publicRoutes = {
  '/splash',
  '/onboarding',
  '/login',
  '/register',
  '/forgot-password',
  '/otp',
  '/set-password',
};

/// Also open without an account: looking around. Everything else belongs to a
/// person and asks them to sign in.
const _guestRoutes = {
  '/home', '/community', '/services', '/profile', '/categories', '/advice',
  '/transport', '/weather', '/prices', '/post', '/business', '/products',
  '/product', '/seller', '/sellers', '/search', '/favorites', '/cart',
  '/settings', '/help', '/location-permission', '/terms', '/privacy', //
};

OtpPurpose _purpose(GoRouterState s) =>
    s.uri.queryParameters['purpose'] == 'reset'
        ? OtpPurpose.resetPassword
        : OtpPurpose.register;

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final loggedIn = ref.read(authControllerProvider) != null;
      final path = state.matchedLocation;
      if (!loggedIn &&
          !_publicRoutes.contains(path) &&
          !_guestRoutes.contains('/${path.split('/')[1]}')) {
        return Uri(
            path: '/login',
            queryParameters: {'next': state.uri.toString()}).toString();
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
          path: '/login',
          builder: (_, s) => LoginScreen(next: s.uri.queryParameters['next'])),
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      GoRoute(
        path: '/register',
        builder: (_, _) =>
            const PhoneEntryScreen(purpose: OtpPurpose.register),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) =>
            const PhoneEntryScreen(purpose: OtpPurpose.resetPassword),
      ),
      GoRoute(
        path: '/otp',
        builder: (_, s) => OtpScreen(
          phone: s.uri.queryParameters['phone'] ?? '',
          purpose: _purpose(s),
        ),
      ),
      GoRoute(
        path: '/set-password',
        builder: (_, s) => SetPasswordScreen(
          phone: s.uri.queryParameters['phone'] ?? '',
          purpose: _purpose(s),
        ),
      ),
      GoRoute(
          path: '/profile-setup',
          builder: (_, _) => const ProfileSetupScreen()),
      GoRoute(
          path: '/location-permission',
          builder: (_, _) => const LocationPermissionScreen()),

      // ---- bottom navigation ----------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/community',
                builder: (_, _) => const CommunityScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/my-orders', builder: (_, _) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/profile', builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      // ---- full-screen pages ----------------------------------------------
      GoRoute(path: '/services', builder: (_, _) => const ServicesScreen()),
      GoRoute(
          path: '/categories', builder: (_, _) => const CategoriesScreen()),
      GoRoute(
        path: '/orders',
        builder: (_, s) => OrdersScreen(
            initialTab: s.uri.queryParameters['tab'] == 'sales' ? 1 : 0),
      ),
      GoRoute(
        path: '/advice',
        builder: (_, _) => const CommunityScreen(
            topic: PostType.advice, title: 'কৃষি পরামর্শ'),
      ),
      GoRoute(path: '/transport', builder: (_, _) => const TransportScreen()),
      GoRoute(
        path: '/add-product',
        builder: (_, s) => NewProductScreen(
          startVoice: s.uri.queryParameters['voice'] == '1',
          startPhoto: s.uri.queryParameters['photo'] == '1',
        ),
      ),
      GoRoute(path: '/buyers', builder: (_, _) => const NearbyBuyersScreen()),
      GoRoute(
          path: '/helpers', builder: (_, _) => const FamilyHelpersScreen()),
      GoRoute(path: '/work', builder: (_, _) => const WorkScreen()),
      GoRoute(path: '/earnings', builder: (_, _) => const EarningsScreen()),
      GoRoute(
          path: '/book-trip',
          builder: (_, s) =>
              TripBookingScreen(vehicleId: s.uri.queryParameters['vehicle'])),
      GoRoute(
          path: '/trip/:id',
          builder: (_, s) => TripScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/weather', builder: (_, _) => const WeatherScreen()),
      GoRoute(path: '/prices', builder: (_, _) => const PricesScreen()),
      GoRoute(
        path: '/post/:id',
        builder: (_, s) => PostScreen(postId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/new-post',
        builder: (_, s) => NewPostScreen(
          type: PostType.values
                  .asNameMap()[s.uri.queryParameters['type']] ??
              PostType.general,
          pickPhoto: s.uri.queryParameters['photo'] == '1',
          text: s.uri.queryParameters['text'] ?? '',
        ),
      ),
      GoRoute(
        path: '/services/:category',
        builder: (_, s) =>
            BusinessListScreen(categoryId: s.pathParameters['category']!),
      ),
      GoRoute(
        path: '/business/:id',
        builder: (_, s) => BusinessScreen(businessId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/verify', builder: (_, _) => const VerifyScreen()),
      GoRoute(
        path: '/my-businesses',
        builder: (_, _) => const MyBusinessesScreen(),
      ),
      GoRoute(
        path: '/edit-business/:id',
        builder: (_, s) =>
            EditBusinessScreen(businessId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/add-business',
        builder: (_, s) =>
            AddBusinessScreen(categoryId: s.uri.queryParameters['category']),
      ),
      GoRoute(
        path: '/bookings',
        builder: (_, s) => BookingsScreen(
            initialTab: s.uri.queryParameters['tab'] == 'incoming' ? 1 : 0),
      ),
      GoRoute(
        path: '/products',
        builder: (_, s) => ProductListScreen(
          args: ProductListArgs.fromQuery(s.uri.queryParameters),
        ),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (_, s) =>
            ProductDetailsScreen(productId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/seller/:id',
        builder: (_, s) =>
            SellerProfileScreen(sellerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/search',
        builder: (_, s) =>
            SearchScreen(initialQuery: s.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(path: '/sellers', builder: (_, _) => const SellersListScreen()),
      GoRoute(path: '/favorites', builder: (_, _) => const FavoritesScreen()),
      GoRoute(
          path: '/dashboard',
          builder: (_, _) => const SellerDashboardScreen()),
      GoRoute(
          path: '/my-products', builder: (_, _) => const MyProductsScreen()),
      GoRoute(
        path: '/edit-product/:id',
        builder: (_, s) =>
            EditProductScreen(productId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (_, s) => OrderDetailsScreen(orderId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/chats', builder: (_, _) => const ChatListScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (_, s) =>
            ChatScreen(conversationId: s.pathParameters['id']!),
      ),
      GoRoute(
          path: '/notifications',
          builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),
      GoRoute(
          path: '/terms', builder: (_, _) => const LegalScreen.terms()),
      GoRoute(
          path: '/privacy', builder: (_, _) => const LegalScreen.privacy()),
      GoRoute(
          path: '/change-password',
          builder: (_, _) => const ChangePasswordScreen()),
      GoRoute(
          path: '/delete-account',
          builder: (_, _) => const DeleteAccountScreen()),
      GoRoute(
          path: '/edit-profile',
          builder: (_, _) => const EditProfileScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('পাতা পাওয়া যায়নি')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/home'),
          child: const Text('হোমে ফিরে যান'),
        ),
      ),
    ),
  );
});
