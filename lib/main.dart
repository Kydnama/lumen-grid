import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/home_screen.dart';
import 'services/progress_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  final progressStore = await ProgressStore.load();
  runApp(LumenGridApp(progressStore: progressStore));
}

class LumenGridApp extends StatelessWidget {
  final ProgressStore progressStore;

  const LumenGridApp({super.key, required this.progressStore});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progressStore,
      builder: (context, _) {
        AppTheme.setPalette(progressStore.selectedTheme);
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: AppTheme.bgDeep,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
        );
        return MaterialApp(
          title: 'Lumen Grid',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme(),
          home: HomeScreen(progressStore: progressStore),
        );
      },
    );
  }
}
