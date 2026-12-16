import 'package:go_router/go_router.dart';
import 'package:whirled_secrets/ui/home/home.dart';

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
  ],
);
