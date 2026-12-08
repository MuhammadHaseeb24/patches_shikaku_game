import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'providers/app_state.dart';
import 'providers/game_provider.dart';
import 'screens/splash_screen.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  final app = AppState()..load();
  runApp(PatchesApp(app: app));
}

class PatchesApp extends StatefulWidget {
  final AppState app;
  const PatchesApp({super.key, required this.app});

  @override
  State<PatchesApp> createState() => _PatchesAppState();
}

class _PatchesAppState extends State<PatchesApp> with WidgetsBindingObserver {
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AudioService.instance.onResume();
    } else if (state == AppLifecycleState.paused) {
      AudioService.instance.onPause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: widget.app),
        ChangeNotifierProvider<GameProvider>(create: (_) => GameProvider(widget.app)),
      ],
      child: MaterialApp(
        title: 'Patches',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.btnBlue),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
