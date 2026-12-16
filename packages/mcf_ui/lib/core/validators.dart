/// Pure validators — unit-tested.
///
/// OTP rule from the brief: accept any six-digit code except `000000`.
/// `000000` (or malformed input handled by the field) counts as a wrong
/// attempt; three wrong attempts fail the wallet flow.
abstract final class OtpValidator {
  /// Required code length.
  static const int length = 6;

  /// The single rejected code. Every other 6-digit code is accepted
  /// (this is a demo rule from the brief — a real app would compare
  /// against a server-issued code instead).
  static const String rejectedCode = '000000';

  /// Wrong attempts allowed before the wallet flow fails.
  static const int maxAttempts = 3;

  /// Returns null when valid, otherwise a user-facing error message.
  /// `null` return = valid is the convention the UI relies on.
  static String? validate(String? code) {
    // Empty input gets its own friendly message (not "incorrect").
    if (code == null || code.isEmpty) return 'Enter the 6-digit code.';

    // Anything that is not exactly 6 digits (too short, letters, spaces)
    // is a format error — the wallet screen shows this WITHOUT counting
    // it as a failed attempt.
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      return 'Enter all 6 digits.';
    }

    // The one rejected code counts as a wrong attempt (handled by caller).
    if (code == rejectedCode) return 'That code is incorrect. Try again.';

    // All checks passed.
    return null;
  }

  /// Boolean convenience wrapper around [validate] for one-line checks.
  static bool isAccepted(String code) => validate(code) == null;
}

/// Document upload rules: JPG/PNG/PDF, max 5 MB.
abstract final class DocumentFileValidator {
  /// 5 MiB in bytes. Files larger than this are rejected before upload.
  static const int maxBytes = 5 * 1024 * 1024;

  /// Extensions accepted, lowercase, without the dot.
  /// JPG covers both .jpg and .jpeg camera output.
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'pdf'};

  /// Extracts the lowercase extension from a path or file name.
  /// Handles Windows (`\`) and POSIX (`/`) separators, names with no
  /// dot (returns ''), and trailing dots (returns '').
  static String extensionOf(String pathOrName) {
    final base = pathOrName.split(RegExp(r'[/\\]')).last;
    final dot = base.lastIndexOf('.');
    if (dot < 0 || dot == base.length - 1) return '';
    return base.substring(dot + 1).toLowerCase();
  }

  /// Returns null when valid, otherwise a user-facing error.
  /// Checks run cheapest-first: type → empty → size.
  static String? validate({required String fileName, required int sizeBytes}) {
    final ext = extensionOf(fileName);
    if (!allowedExtensions.contains(ext)) {
      return 'Use a JPG, PNG or PDF file.';
    }
    // A 0-byte pick usually means the picker returned metadata without
    // file contents — tell the user to choose another file.
    if (sizeBytes <= 0) return 'That file is empty. Choose another file.';
    if (sizeBytes > maxBytes) return 'That file is larger than 5 MB.';
    return null;
  }

  /// True when [ext] (with or without a leading dot, any case) is allowed.
  static bool isAllowedExtension(String ext) =>
      allowedExtensions.contains(ext.toLowerCase().replaceAll('.', ''));
}