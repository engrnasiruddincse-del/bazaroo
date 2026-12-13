import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/interfaces/auth_repository.dart';
import '../../features/authentication/auth_controller.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/otp_screen.dart';
import '../../features/authentication/screens/phone_entry_screen.dart';
import '../../features/authentication/screens/profile_setup_screen.dart';
import '../../features/authentication/screens/set_password_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/chat/screens/chat_list_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/location/screens/location_permission_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/orders/screens/order_details_screen.dart';
import '../../features/orders/screens/orders_screen.dart';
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
import '../../features/sell/sell_screen.dart';
import '../../features/seller_dashboard/seller_dashboard_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/splash/splash_screen.dart';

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
      if (!loggedIn && !_publicRoutes.contains(path)) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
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
                path: '/categories',
                builder: (_, _) => const CategoriesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/sell', builder: (_, _) => const SellScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/orders',
              builder: (_, s) => OrdersScreen(
                  initialTab: s.uri.queryParameters['tab'] == 'sales' ? 1 : 0),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/profile', builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      // ---- full-screen pages ----------------------------------------------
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
            SellScreen(editProductId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/add-product',
        builder: (_, _) => const SellScreen(standalone: true),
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
