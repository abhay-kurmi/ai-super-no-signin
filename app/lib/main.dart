import 'package:flutter/material.dart';

import 'core/app_state.dart';
import 'core/storage.dart';
import 'core/theme.dart';
import 'screens/splash_screen.dart';
import 'widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocalStore();
  await store.init();
  final state = AppState(store);
  await state.init();
  runApp(AiSuperApp(state: state));
}

class AiSuperApp extends StatefulWidget {
  const AiSuperApp({super.key, required this.state});
  final AppState state;

  @override
  State<AiSuperApp> createState() => _AiSuperAppState();
}

class _AiSuperAppState extends State<AiSuperApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final accent = AiSuperColors.accentFromHex(widget.state.accentHex);
        return MaterialApp(
          title: 'AI SUPER',
          debugShowCheckedModeBanner: false,
          themeMode: widget.state.themeMode,
          theme: buildAiSuperTheme(brightness: Brightness.light, accent: accent),
          darkTheme: buildAiSuperTheme(brightness: Brightness.dark, accent: accent),
          home: _showSplash
              ? SplashScreen(
                  onFinished: () {
                    if (mounted) setState(() => _showSplash = false);
                  },
                )
              : AppShell(state: widget.state),
        );
      },
    );
  }
}
