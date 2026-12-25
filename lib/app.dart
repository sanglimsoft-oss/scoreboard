import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import 'data/games_controller.dart';
import 'features/home/home_page.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key, this.locale});

  /// Forces a language; the system language is used when null.
  final Locale? locale;

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    ref.listen(saveErrorProvider, (_, _) {
      final korean =
          Localizations.localeOf(_messenger.currentContext!).languageCode ==
          'ko';
      _messenger.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            korean
                ? '저장하지 못했습니다. 저장 공간을 확인해 주세요.'
                : 'Could not save. Check the free space on your device.',
          ),
        ),
      );
    });
    return MaterialApp(
      builder: (context, child) => GestureDetector(
        // 빈 곳을 누르면 키보드를 닫는다.
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      locale: widget.locale,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: sanglimTheme(Brightness.light),
      darkTheme: sanglimTheme(Brightness.dark),
      home: const HomePage(),
    );
  }
}
