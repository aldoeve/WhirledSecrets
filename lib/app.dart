import 'package:material_ui/material_ui.dart';

import 'package:whirled_secrets/consts/app_colors.dart';

import 'consts/app_consts.dart';
import 'router.dart';

class WitheredSecrets extends StatelessWidget {
  const WitheredSecrets({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: appName,
      routerConfig: router,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.skyBlue,
          onPrimary: AppColors.onSkyBlue,
          surface: AppColors.background,
          onSurface: AppColors.text,
          outline: AppColors.orange,
        ),
      ),
    );
  }
}
