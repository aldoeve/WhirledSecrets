enum AppRoutes {
  splash('/splash'),
  login('/login');

  const AppRoutes(this.path);
  final String path;
}