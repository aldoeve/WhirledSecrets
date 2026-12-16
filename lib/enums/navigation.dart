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
