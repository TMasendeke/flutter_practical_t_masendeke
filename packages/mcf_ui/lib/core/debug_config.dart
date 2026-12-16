import 'package:flutter/foundation.dart';

/// Debug-only switches, surfaced in the in-app Debug panel (dashboard).
/// These make failure/empty/not-eligible paths reachable for reviewers
/// without special builds. Release builds ignore them in the UI.
///
/// Every switch here maps to a required product state:
/// - simulateRepositoryFailure → error screen with Retry
/// - emptyActivity             → empty activity state
/// - cardNotEligible           → wallet "not eligible" path
/// - livenessShouldFail        → selfie-check failure advice state
/// - livenessShouldTimeout     → selfie-check timeout state
/// - simulateCameraDenied      → permanently-denied permission panel
class DebugConfig extends ChangeNotifier {
  /// Next dashboard load / pull-to-refresh throws a BankingException.
  bool simulateRepositoryFailure = false;

  /// Next load returns zero activity items → empty state.
  bool emptyActivity = false;

  /// Forces the bundled card to report eligibleForWallet = false.
  bool cardNotEligible = false;

  /// Mock liveness fails on the last pose (failure-advice screen).
  bool livenessShouldFail = false;

  /// Mock liveness never completes a pose (timeout screen).
  bool livenessShouldTimeout = false;

  /// Skips the real permission prompt and shows the
  /// permanently-denied panel (with Open Settings) instead.
  bool simulateCameraDenied = false;

  /// Apply several changes at once, then notify listeners exactly once
  /// (the Debug panel rebuilds from this notification).
  void update(void Function(DebugConfig d) mutate) {
    mutate(this);
    notifyListeners();
  }

  /// Return every switch to its off/default state.
  void reset() {
    simulateRepositoryFailure = false;
    emptyActivity = false;
    cardNotEligible = false;
    livenessShouldFail = false;
    livenessShouldTimeout = false;
    simulateCameraDenied = false;
    notifyListeners();
  }
}