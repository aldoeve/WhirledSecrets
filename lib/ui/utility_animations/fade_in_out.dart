import 'dart:math';
import 'package:material_ui/material_ui.dart';

import 'package:whirled_secrets/consts/app_consts.dart';

class FadeInOut extends StatelessWidget {
  const FadeInOut({
    super.key,
    required this.child,
    required this.onDone
  });
  final Widget child;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animationBegin, end: animationEnd),
      duration: const Duration(seconds: animationDurationSecs),
      onEnd: onDone,
      builder: (_, value, child) =>
        Opacity(opacity: sin(value * pi), child: child),
      child: child,
    );
  }
}