import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/categories/categories_screen.dart';
import '../screens/item_detail/item_detail_screen.dart';
import '../screens/add_item/add_item_screen.dart';
import '../screens/booking/booking_screen.dart';
import '../screens/checkout/checkout_screen.dart';
import '../screens/booking_confirmed/booking_confirmed_screen.dart';
import '../screens/my_bookings/my_bookings_screen.dart';
import '../core/theme/app_theme.dart';
import '../models/item_model.dart';
import '../services/fcm_service.dart';

class RentEverythingApp extends StatelessWidget {
  const RentEverythingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'RentEverything',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
    );
  }
}

final GoRouter _router = GoRouter(
  navigatorKey: FcmService.navigatorKey,
  initialLocation: '/splash',
  redirect: (context, state) {
    final isLoggedIn = FirebaseAuth.instance.currentUser != null;
    final isAuthRoute = state.matchedLocation == '/login' ||
        state.matchedLocation == '/register' ||
        state.matchedLocation == '/splash';

    // Let splash handle the redirect logic itself
    if (state.matchedLocation == '/splash') return null;

    // Redirect unauthenticated users to login for protected screens
    if (!isLoggedIn && !isAuthRoute) return '/login';

    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      name: 'splash',
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (_, __) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      name: 'register',
      builder: (_, __) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/',
      name: 'home',
      builder: (_, __) => const HomeScreen(),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (_, __) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/categories',
      name: 'categories',
      builder: (_, __) => const CategoriesScreen(),
    ),
    GoRoute(
      path: '/item/:id',
      name: 'item_detail',
      builder: (context, state) {
        final item = state.extra as RentalItem;
        return ItemDetailScreen(item: item);
      },
    ),
    GoRoute(
      path: '/add-item',
      name: 'add_item',
      builder: (_, __) => const AddItemScreen(),
    ),
    GoRoute(
      path: '/book/:itemId',
      name: 'booking',
      builder: (context, state) {
        final item = state.extra as RentalItem;
        return BookingScreen(item: item);
      },
    ),
    GoRoute(
      path: '/checkout/:itemId',
      name: 'checkout',
      builder: (context, state) {
        final data = state.extra as Map<String, dynamic>;
        return CheckoutScreen(
          item: data['item'] as RentalItem,
          pickupDate: data['pickupDate'] as DateTime,
          returnDate: data['returnDate'] as DateTime,
          totalAmount: data['totalAmount'] as double,
          rentalCharge: data['rentalCharge'] as double,
          days: data['days'] as int,
        );
      },
    ),
    GoRoute(
      path: '/booking-confirmed',
      name: 'booking_confirmed',
      builder: (_, __) => const BookingConfirmedScreen(),
    ),
    GoRoute(
      path: '/my-bookings',
      name: 'my_bookings',
      builder: (_, __) => const MyBookingsScreen(),
    ),
  ],
);
