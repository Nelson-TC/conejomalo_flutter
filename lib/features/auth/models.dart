class Session {
  final String sub;
  final String email;
  final String name;
  final String role;
  final List<String> permissions;
  const Session({
    required this.sub,
    required this.email,
    required this.name,
    required this.role,
    required this.permissions,
  });

  bool get isAdmin => permissions.contains('admin:access');
  bool get canAccessAdmin => isAdmin || permissions.contains('dashboard:access');
}
