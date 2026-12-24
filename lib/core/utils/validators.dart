final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _username = RegExp(r'^[a-z0-9_.]{3,30}$');

bool isValidEmail(String? value) => _email.hasMatch(value?.trim() ?? '');

/// At least 8 characters with a number.
bool isStrongPassword(String? value) =>
    value != null && value.length >= 8 && value.contains(RegExp(r'\d'));

bool isValidUsername(String? value) =>
    _username.hasMatch(value?.trim().toLowerCase() ?? '');

/// Accepts local and international numbers, with spaces, dots or dashes.
bool isValidPhone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'[\s.\-()]'), '');
  return RegExp(r'^\+?\d{8,15}$').hasMatch(digits);
}
