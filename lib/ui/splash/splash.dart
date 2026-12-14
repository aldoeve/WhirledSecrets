import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/enums/navigation.dart';
import '../utility_animations/fade_in_out.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FadeInOut(
          child: Text(appName),
          onDone: () => context.go(AppRoutes.login.path),
        ),
      ),
    );
  }
}