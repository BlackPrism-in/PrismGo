import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/alerts.dart';
import '../features/approvals/approvals_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/offline_screen.dart';
import '../features/auth/session_controller.dart';
import '../features/auth/profile_screen.dart';
import '../features/dispatch/assign_screen.dart';
import '../features/dispatch/dispatch_screen.dart';
import '../features/home/home_screen.dart';
import '../features/notifications/alerts_setup_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/requests/request_detail_screen.dart';
import '../features/requests/request_form_screen.dart';
import '../features/requests/requests_screen.dart';
import '../features/requests/requests_providers.dart';
import '../features/tracking/fleet_map_screen.dart';
import '../shared/motion.dart';
import 'shell.dart';

/// Rebuilds routing whenever the session changes (login, logout, expiry).
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  String? transportOnly(BuildContext context, GoRouterState state) =>
      isTransport(ref.read(sessionControllerProvider).value) ? null : '/';

  String? travellerOnly(BuildContext context, GoRouterState state) =>
      canRequest(ref.read(sessionControllerProvider).value) ? null : '/';

  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      if (session.isLoading) return '/splash';
      if (session.hasError) return '/offline';
      final loggedIn = session.value != null;
      final at = state.matchedLocation;
      const publicPages = {'/login'};
      if (!loggedIn) return publicPages.contains(at) ? null : '/login';
      if (needsProfile(session.value!)) {
        return at == '/profile' ? null : '/profile';
      }
      if (ref.read(alertsProvider).needsSetup) {
        return at == '/alerts' ? null : '/alerts';
      }
      if (publicPages.contains(at) ||
          at == '/splash' ||
          at == '/offline' ||
          at == '/profile') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/alerts',
        builder: (context, state) => const AlertsSetupScreen(),
      ),
      GoRoute(
        path: '/offline',
        builder: (context, state) => const OfflineScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => _tab(
              state,
              Consumer(
                builder: (context, ref, _) {
                  final me = ref.watch(sessionControllerProvider).value;
                  return me == null
                      ? const SizedBox.shrink()
                      : HomeScreen(me: me);
                },
              ),
            ),
          ),
          GoRoute(
            path: '/requests',
            redirect: travellerOnly,
            pageBuilder: (context, state) =>
                _tab(state, const RequestsScreen()),
          ),
          GoRoute(
            path: '/approvals',
            pageBuilder: (context, state) =>
                _tab(state, const ApprovalsScreen()),
          ),
          GoRoute(
            path: '/dispatch',
            redirect: transportOnly,
            pageBuilder: (context, state) =>
                _tab(state, const DispatchScreen()),
          ),
          GoRoute(
            path: '/live',
            redirect: transportOnly,
            pageBuilder: (context, state) =>
                _tab(state, const FleetMapScreen()),
          ),
          GoRoute(
            path: '/notifications',
            pageBuilder: (context, state) =>
                _tab(state, const NotificationsScreen()),
          ),
        ],
      ),
      // Full-screen pages pushed over the tabs.
      GoRoute(
        path: '/requests/new',
        redirect: travellerOnly,
        builder: (context, state) =>
            RequestFormScreen(againId: state.uri.queryParameters['again']),
      ),
      GoRoute(
        path: '/requests/:id',
        builder: (context, state) =>
            RequestDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/requests/:id/assign',
        redirect: transportOnly,
        builder: (context, state) =>
            AssignScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/requests/:id/edit',
        builder: (context, state) =>
            RequestFormScreen(requestId: state.pathParameters['id']),
      ),
    ],
  );
});

/// Tabs slide a little and fade, so changing place feels like moving along.
Page<void> _tab(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 320),
  reverseTransitionDuration: const Duration(milliseconds: 160),
  transitionsBuilder: (context, a, _, child) => calm(context)
      ? child
      : FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: a, curve: travel)),
            child: child,
          ),
        ),
);
