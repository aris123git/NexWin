import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/auth/auth_screen.dart';
import '../screens/company/company_dashboard_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/kyc/kyc_screen.dart';
import '../screens/leaderboard/leaderboard_screen.dart';
import '../screens/lottery/buy_tickets_screen.dart';
import '../screens/partners/partners_screen.dart';
import '../screens/payments/payments_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/qr/qr_claim_screen.dart';
import '../screens/rewards/marketplace_screen.dart';
import '../screens/rewards/rewards_screen.dart';
import '../screens/rewards/withdrawal_screen.dart';
import '../screens/scratch/scratch_screen.dart';
import '../screens/shell/shell_screen.dart';
import '../screens/wallet/wallet_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/auth',
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/auth';
      if (auth.status == AuthStatus.unknown) return null;
      if (!auth.isAuthenticated && !loggingIn) return '/auth';
      if (auth.isAuthenticated && loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/scratch/:ticketId',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => ScratchScreen(
          ticketId: state.pathParameters['ticketId']!,
        ),
      ),
      GoRoute(
        path: '/marketplace',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const MarketplaceScreen(),
      ),
      GoRoute(
        path: '/withdraw',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const WithdrawalScreen(),
      ),
      GoRoute(
        path: '/payments',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const PaymentsScreen(),
      ),
      GoRoute(
        path: '/qr-claim',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const QrClaimScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/company',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const CompanyDashboardScreen(),
      ),
      GoRoute(
        path: '/admin',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/buy-tickets',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const BuyTicketsScreen(),
      ),
      GoRoute(
        path: '/wallet',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/kyc',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const KycScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/rewards',
                builder: (context, state) => const RewardsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/partners',
                builder: (context, state) => const PartnersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Bridge Riverpod auth → go_router refresh.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(this._ref) {
    _ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}
