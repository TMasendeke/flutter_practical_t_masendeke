import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Result of a device-authentication attempt.
/// Kept as an enum (not bool) because "unavailable" needs different UX
/// from "failed": unavailable → offer the demo-passcode fallback dialog;
/// failed → tell the user authentication failed and keep details hidden.
enum AuthOutcome { success, failed, unavailable }

/// Device authentication (biometrics or device passcode).
/// Card details are never logged — outcomes only.
abstract class DeviceAuthService {
  /// Prompt the user with [reason] shown by the OS biometric sheet.
  Future<AuthOutcome> authenticate(String reason);
}

/// Real implementation backed by the `local_auth` plugin
/// (Android BiometricPrompt / iOS Face ID + Touch ID + passcode).
class LocalDeviceAuthService implements DeviceAuthService {
  LocalDeviceAuthService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    try {
      // Can this device do authentication at all?
      // (false on most simulators/emulators without enrolled biometrics)
      final supported = await _auth.isDeviceSupported();
      final canBio = await _auth.canCheckBiometrics;
      if (!supported && !canBio) return AuthOutcome.unavailable;

      // biometricOnly: false is deliberate — it allows the device
      // PASSCODE as fallback when biometrics fail/are unavailable,
      // which is what the brief requires ("biometrics or device passcode").
      // stickyAuth: true keeps the prompt alive across app-switches
      // instead of cancelling if the OS interrupts it.
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // allows device passcode fallback
          stickyAuth: true,
        ),
      );
      return ok ? AuthOutcome.success : AuthOutcome.failed;
    } on PlatformException {
      // Plugin-level failure (no hardware, OS error, ...) — treat as
      // "unavailable" so the UI can offer its fallback path.
      // NOTE: we never log the exception details or any card data.
      return AuthOutcome.unavailable;
    } catch (_) {
      // MissingPluginException in tests/previews lands here too.
      return AuthOutcome.unavailable;
    }
  }
}

/// Always returns a canned outcome — used by widget tests and previews
/// so tests never depend on real biometric hardware or platform channels
/// (which never resolve inside the fake-async test zone).
class FakeDeviceAuthService implements DeviceAuthService {
  FakeDeviceAuthService({this.outcome = AuthOutcome.success});

  /// Mutable so a test can flip success/failure/unavailable mid-test.
  AuthOutcome outcome;

  @override
  Future<AuthOutcome> authenticate(String reason) async => outcome;
}
