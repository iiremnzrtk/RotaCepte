import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/assistant_screen.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/screens/kvkk_screen.dart';
import '../../features/auth/screens/language_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/discover/screens/home_screen.dart';
import '../../features/discover/screens/place_detail_screen.dart';
import '../../features/map/map_screen.dart';
import '../../features/offline/offline_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/planner/route_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/shell/app_shell.dart';
import '../settings/locale_controller.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const language = '/language';
  static const login = '/login';
  static const register = '/register';
  static const kvkk = '/kvkk';
  static const home = '/home';
  static const map = '/map';
  static const assistant = '/assistant';
  static const profile = '/profile';
  static const planner = '/planner';
  static const offline = '/offline';

  static String route(String id) => '/route/${Uri.encodeComponent(id)}';

  static String place(String id) => '$home/place/$id';
}

/// Sıra: dil seçimi, oturumun okunması, giriş, uygulama.
String? resolveRedirect({
  required String location,
  required bool hasLocale,
  required Session? session,
}) {
  String? to(String target) => location == target ? null : target;

  if (!hasLocale) return to(Routes.language);
  return switch (session) {
    null => to(Routes.splash),
    SignedOut() =>
      const {Routes.login, Routes.register, Routes.kvkk}.contains(location) ? null : Routes.login,
    GuestSession() =>
      const {Routes.splash, Routes.language}.contains(location) ? Routes.home : null,
    SignedIn() =>
      const {Routes.splash, Routes.language, Routes.login, Routes.register}.contains(location)
          ? Routes.home
          : null,
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(localeProvider, (_, _) => refresh.value++);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);

  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      return resolveRedirect(
        location: state.matchedLocation,
        hasLocale: ref.read(localeProvider) != null,
        // Güvenli depo beklenmedik bir hata verirse giriş ekranı açılır.
        session: auth.hasError ? const SignedOut() : auth.value,
      );
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: Routes.language, builder: (_, _) => const LanguageScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(path: Routes.kvkk, builder: (_, _) => const KvkkScreen()),
      GoRoute(path: Routes.planner, builder: (_, _) => const PlannerScreen()),
      GoRoute(
        path: '/route/:id',
        builder: (_, state) => RouteScreen(routeId: state.pathParameters['id']!),
      ),
      GoRoute(path: Routes.offline, builder: (_, _) => const OfflineScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'place/:id',
                    parentNavigatorKey: rootKey,
                    builder: (_, state) => PlaceDetailScreen(placeId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.map, builder: (_, _) => const MapScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.assistant, builder: (_, _) => const AssistantScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen())],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
