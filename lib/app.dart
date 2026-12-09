import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/settings.dart';
import 'domain/language.dart';
import 'ui/shell.dart';
import 'ui/strings.dart';
import 'ui/theme.dart';

class App extends StatelessWidget {
  const App({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    // The settings object is the only writer of AppLanguage.code, so reading it here keeps the
    // strings table, the locale and the direction in agreement on every rebuild.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        AppLanguage.code = settings.language;
        return MaterialApp(
          onGenerateTitle: (_) => S.appName,
          debugShowCheckedModeBanner: false,
          theme: controlRoomTheme(Brightness.light),
          darkTheme: controlRoomTheme(Brightness.dark),
          locale: Locale(AppLanguage.code),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AppShell(settings: settings),
        );
      },
    );
  }
}
