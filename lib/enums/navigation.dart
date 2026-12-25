/// The navigation routes of the app, each paired with its URL-style path.
///
/// Use [path] when registering or navigating to a route, so that path strings
/// are defined in one place:
///
/// ```dart
/// Navigator.pushNamed(context, AppRoutes.settings.path);
/// ```
enum AppRoutes {
  splash('/splash'),
  login('/login'),
  home('/home'),
  random('/random_password'),
  deterministic('/deterministic_password'),
  settings('/settings');

  const AppRoutes(this.path);
  final String path;
}
