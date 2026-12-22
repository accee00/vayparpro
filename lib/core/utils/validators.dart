/// Form field validators. Each returns an error message, or null when valid.
class Validators {
  Validators._();

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static const int minPasswordLength = 8;

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  /// Sign in only checks that a password was entered.
  static String? requiredPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  /// Sign up enforces a minimum length.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Create a password';
    if (value.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() password) {
    return (value) {
      if (value == null || value.isEmpty) return 'Re-enter your password';
      if (value != password()) return 'Passwords do not match';
      return null;
    };
  }

  static final RegExp _phonePattern = RegExp(r'^[0-9+\-\s()]{7,15}$');
  static final RegExp _upiPattern = RegExp(r'^[a-zA-Z0-9._\-]{2,}@[a-zA-Z]{2,}$');
  static final RegExp _gstinPattern = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
  );

  static String? requiredField(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? phoneNumber(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Enter a contact number';
    if (!_phonePattern.hasMatch(phone)) return 'Enter a valid phone number';
    return null;
  }

  static String? upiIdOptional(String? value) {
    final vpa = value?.trim() ?? '';
    if (vpa.isEmpty) return null;
    if (!_upiPattern.hasMatch(vpa)) return 'Use format like yourshop@upi';
    return null;
  }

  static String? gstinOptional(String? value) {
    final gstin = value?.trim().toUpperCase() ?? '';
    if (gstin.isEmpty) return null;
    if (!_gstinPattern.hasMatch(gstin)) return 'Enter a valid 15-character GSTIN';
    return null;
  }
}
