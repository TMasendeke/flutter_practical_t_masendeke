import 'package:flutter/material.dart';
import 'package:mcf_ui/mcf_ui.dart';

import 'core/auth_service.dart';
import 'core/debug_config.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'state/app_state.dart';

/// Root app: system theme + remembered in-app override, and an app-switcher
/// privacy cover (details hidden whenever the app is inactive/backgrounded).
class WireMitApp extends StatefulWidget {
  const WireMitApp({
    super.key,
    required this.state,
    required this.debug,
    this.authService,
  });

  final AppState state;
  final DebugConfig debug;
  final DeviceAuthService? authService;

  @override
  State<WireMitApp> createState() => _WireMitAppState();
}

class _WireMitAppState extends State<WireMitApp> with WidgetsBindingObserver {
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    final hide =
        lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden;
    if (hide != _obscured && mounted) setState(() => _obscured = hide);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return MaterialApp(
          title: 'WireMit',
          debugShowCheckedModeBanner: false,
          theme: mcfLightTheme,
          darkTheme: mcfDarkTheme,
          themeMode: widget.state.themeMode,
          home: Stack(
            children: [
              DashboardScreen(
                state: widget.state,
                debug: widget.debug,
                authService: widget.authService,
              ),
              if (_obscured)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.light.background,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline, size: 48),
                          SizedBox(height: 12),
                          Text(
                            'WireMit\nCard details hidden',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
