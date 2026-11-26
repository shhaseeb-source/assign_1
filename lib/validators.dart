class Validators {
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Please enter your name' : null;

  static String? email(String? v) => (v != null && _emailRe.hasMatch(v.trim()))
      ? null
      : 'Enter a valid email address';

  static String? phone(String? value) =>
      value != null && RegExp(r'^03\d{9}$').hasMatch(value.trim())
      ? null
      : 'Enter 11 digits starting with 03';

  static String? requiredField(String? value, String field) =>
      value == null || value.trim().isEmpty ? 'Enter your $field' : null;

  static String? password(String? v) => (v != null && v.length >= 6)
      ? null
      : 'Password must be at least 6 characters';
}
