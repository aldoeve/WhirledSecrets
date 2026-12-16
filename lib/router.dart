import 'package:go_router/go_router.dart';
import 'package:whirled_secrets/ui/deterministic/deterministic.dart';
import 'package:whirled_secrets/ui/home/home.dart';
import 'package:whirled_secrets/ui/random/random.dart';
import 'package:whirled_secrets/ui/settings/settings.dart';

import 'enums/navigation.dart';
import 'ui/splash/splash.dart';
import 'ui/login/login.dart';

final router = GoRouter(
  initialLocation: AppRoutes.splash.path,
  routes: [
    GoRoute(
      path: AppRoutes.splash.path,
      name: AppRoutes.splash.name,
      builder: (_, _) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login.path,
      name: AppRoutes.login.name,
      builder: (_, _) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.home.path,
      name: AppRoutes.home.name,
      builder: (_, _) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.random.path,
      name: AppRoutes.random.name,
      builder: (_, _) => const RandomScreen(),
    ),
    GoRoute(
      path: AppRoutes.deterministic.path,
      name: AppRoutes.deterministic.name,
      builder: (_, _) => const DeterministicScreen(),
    ),
    GoRoute(
      path: AppRoutes.settings.path,
      name: AppRoutes.settings.name,
      builder: (_, _) => const SettingsScreen(),
    ),
  ],
);
