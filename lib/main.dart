import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'constants/app_constants.dart';
import 'screens/home_screen.dart';
import 'services/audio_controller.dart';
import 'services/audio_files.dart';
import 'services/prefs_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await JustAudioBackground.init(
    androidNotificationChannelId: AppConstants.notificationChannelId,
    androidNotificationChannelName: AppConstants.notificationChannelName,
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: true,
    fastForwardInterval: const Duration(seconds: 10),
    rewindInterval: const Duration(seconds: 10),
  );

  final prefs = await PrefsService.create();
  final audioFiles = AudioFiles();
  await audioFiles.init();

  final audioController = AudioController(
    prefs: prefs,
    audioFiles: audioFiles,
  );
  await audioController.init();

  runApp(
    SermonsApp(
      prefs: prefs,
      audioController: audioController,
      audioFiles: audioFiles,
    ),
  );
}

class SermonsApp extends StatefulWidget {
  const SermonsApp({
    super.key,
    required this.prefs,
    required this.audioController,
    required this.audioFiles,
  });

  final PrefsService prefs;
  final AudioController audioController;
  final AudioFiles audioFiles;

  @override
  State<SermonsApp> createState() => _SermonsAppState();
}

class _SermonsAppState extends State<SermonsApp> {
  @override
  void dispose() {
    widget.audioController.dispose();
    widget.audioFiles.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appTitle,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Tajawal',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConstants.maroon,
          primary: AppConstants.maroon,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeScreen(
        prefs: widget.prefs,
        audioController: widget.audioController,
        audioFiles: widget.audioFiles,
      ),
    );
  }
}
