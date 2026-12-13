import 'dart:math';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/enums/navigation.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(seconds: 3),
          onEnd:() => context.go(AppRoutes.login.path),
          builder: (_, value, child) => 
            Opacity(opacity: sin(value * pi), child: child),
          child: Text(appName),
        ),
      ),
    );
  }
}