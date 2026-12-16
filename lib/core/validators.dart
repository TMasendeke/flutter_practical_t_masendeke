/// Pure validators — unit-tested.
///
/// OTP rule from the brief: accept any six-digit code except `000000`.
/// `000000` (or malformed input handled by the field) counts as a wrong
/// attempt; three wrong attempts fail the wallet flow.
abstract final class OtpValidator {
  static const int length = 6;
  static const String rejectedCode = '000000';
  static const int maxAttempts = 3;

  /// Returns null when valid, otherwise a user-facing error.
  static String? validate(String? code) {
    if (code == null || code.isEmpty) return 'Enter the 6-digit code.';
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      return 'Enter all 6 digits.';
    }
    if (code == rejectedCode) return 'That code is incorrect. Try again.';
    return null;
  }

  static bool isAccepted(String code) => validate(code) == null;
}

/// Document upload rules: JPG/PNG/PDF, max 5 MB.
abstract final class DocumentFileValidator {
  static const int maxBytes = 5 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'pdf'};

  static String extensionOf(String pathOrName) {
    final base = pathOrName.split(RegExp(r'[/\\]')).last;
    final dot = base.lastIndexOf('.');
    if (dot < 0 || dot == base.length - 1) return '';
    return base.substring(dot + 1).toLowerCase();
  }

  /// Returns null when valid, otherwise a user-facing error.
  static String? validate({required String fileName, required int sizeBytes}) {
    final ext = extensionOf(fileName);
    if (!allowedExtensions.contains(ext)) {
      return 'Use a JPG, PNG or PDF file.';
    }
    if (sizeBytes <= 0) return 'That file is empty. Choose another file.';
    if (sizeBytes > maxBytes) return 'That file is larger than 5 MB.';
    return null;
  }

  static bool isAllowedExtension(String ext) =>
      allowedExtensions.contains(ext.toLowerCase().replaceAll('.', ''));
}
