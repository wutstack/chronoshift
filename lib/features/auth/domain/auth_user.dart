class AppAuthUser {
  const AppAuthUser({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;

  String get displayLabel {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    if (email.trim().isNotEmpty) return email;
    return 'บัญชี ChronoShift';
  }
}
