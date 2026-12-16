import 'package:flutter/foundation.dart';

/// Debug-only switches, surfaced in the in-app Debug panel (dashboard).
/// These make failure/empty/not-eligible paths reachable for reviewers
/// without special builds. Release builds ignore them in the UI.
class DebugConfig extends ChangeNotifier {
  bool simulateRepositoryFailure = false;
  bool emptyActivity = false;
  bool cardNotEligible = false;
  bool livenessShouldFail = false;
  bool livenessShouldTimeout = false;
  bool simulateCameraDenied = false;

  void update(void Function(DebugConfig d) mutate) {
    mutate(this);
    notifyListeners();
  }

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
