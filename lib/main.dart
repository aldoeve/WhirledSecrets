import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'service/owner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppLifecycleListener(
    onDetach: owner.clear,
  );
  runApp(const WitheredSecrets());
}