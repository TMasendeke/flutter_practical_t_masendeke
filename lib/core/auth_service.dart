import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum AuthOutcome { success, failed, unavailable }

/// Device authentication (biometrics or device passcode).
/// Card details are never logged — outcomes only.
abstract class DeviceAuthService {
  Future<AuthOutcome> authenticate(String reason);
}

class LocalDeviceAuthService implements DeviceAuthService {
  LocalDeviceAuthService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canBio = await _auth.canCheckBiometrics;
      if (!supported && !canBio) return AuthOutcome.unavailable;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // allows device passcode fallback
          stickyAuth: true,
        ),
      );
      return ok ? AuthOutcome.success : AuthOutcome.failed;
    } on PlatformException {
      return AuthOutcome.unavailable;
    } catch (_) {
      return AuthOutcome.unavailable;
    }
  }
}

/// Always succeeds — widget tests and previews.
class FakeDeviceAuthService implements DeviceAuthService {
  FakeDeviceAuthService({this.outcome = AuthOutcome.success});
  AuthOutcome outcome;
  @override
  Future<AuthOutcome> authenticate(String reason) async => outcome;
}
