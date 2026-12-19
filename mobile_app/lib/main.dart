import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'localization/app_localizations.dart';
import 'services/locale_manager.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar styling
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const CropDiseaseApp());
}

class CropDiseaseApp extends StatelessWidget {
  const CropDiseaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleManager.instance.localeNotifier,
      builder: (context, activeLocale, _) {
        return MaterialApp(
          title: 'KrishiRaksha',
          debugShowCheckedModeBanner: false,
          locale: activeLocale,
          supportedLocales: const [
            Locale('kn', 'IN'),
            Locale('kn'),
            Locale('en', 'US'),
            Locale('en'),
          ],
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            // Respect the actively selected LocaleManager locale
            if (activeLocale.languageCode.toLowerCase().startsWith('kn')) {
              return const Locale('kn', 'IN');
            }
            return const Locale('en', 'US');
          },
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2E7D32),
              primary: const Color(0xFF2E7D32),
              secondary: const Color(0xFF43A047),
              surface: const Color(0xFFF7FAF7),
            ),
            scaffoldBackgroundColor: const Color(0xFFF7FAF7),
            fontFamily: 'Roboto',
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
