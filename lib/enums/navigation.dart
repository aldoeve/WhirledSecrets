enum AppRoutes {
  splash('/splash'),
  login('/login'),
  home('/home');

  const AppRoutes(this.path);
  final String path;
}
