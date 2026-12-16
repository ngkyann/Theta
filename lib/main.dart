import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'services/notification_service.dart';
import 'services/usage_monitor_service.dart';
import 'state/theta_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await UsageMonitorService.instance.initialize();
  await NotificationService.instance.initialize();
  runApp(const ThetaApp());
}

class ThetaApp extends StatefulWidget {
  const ThetaApp({super.key, this.controller});

  final ThetaController? controller;

  @override
  State<ThetaApp> createState() => _ThetaAppState();
}

class _ThetaAppState extends State<ThetaApp> {
  late final ThetaController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? ThetaController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  ThemeMode _resolveThemeMode(String pref) {
    switch (pref) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => MaterialApp(
          title: 'Theta',
          debugShowCheckedModeBanner: false,
          theme: FocusResetTheme.buildLightTheme(),
          darkTheme: FocusResetTheme.buildDarkTheme(),
          themeMode: _resolveThemeMode(_controller.settings.themeMode),
          home: MainShell(controller: _controller),
        ),
      );
}
