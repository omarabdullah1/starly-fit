/// Reusable form validators.
abstract final class Validators {
  static String? required(String? v, {String field = 'This field'}) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Enter a valid email';
  }

  static String? crewIdentifier(String? v) {
    if (v == null || v.trim().isEmpty) return 'Username or email is required';
    final s = v.trim();
    if (s.contains('@')) {
      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)
          ? null
          : 'Enter a valid email';
    }
    return RegExp(r'^[a-zA-Z0-9._-]{2,}$').hasMatch(s)
        ? null
        : 'Enter a valid username or email';
  }

  static String? memberIdentifier(String? v) {
    if (v == null || v.trim().isEmpty) return 'Phone or username is required';
    final clean = v.trim().toLowerCase();
    if (clean == 'mem' || clean == 'member') return null;
    final digits = clean.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 8 ? null : 'Enter a valid phone number or "mem"';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    return v.length < 6 ? 'At least 6 characters' : null;
  }

  static String? phone(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Phone is required';
    return digits.length < 8 ? 'Enter a valid phone number' : null;
  }

  static String? number(
    String? v, {
    String field = 'Value',
    double? min,
    double? max,
    bool optional = false,
  }) {
    if (v == null || v.trim().isEmpty) {
      return optional ? null : '$field is required';
    }
    final n = double.tryParse(v.trim());
    if (n == null) return 'Enter a number';
    if (min != null && n < min) return 'Min $min';
    if (max != null && n > max) return 'Max $max';
    return null;
  }
}
