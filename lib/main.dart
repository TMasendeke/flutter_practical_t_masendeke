import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/debug_config.dart';
import 'data/banking_repository.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final debug = DebugConfig();
  final state = AppState(repository: JsonBankingRepository(debug: debug));

  runApp(WireMitApp(state: state, debug: debug));
  unawaited(state.init());
}
