import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/db_platform.dart'
    if (dart.library.js_interop) 'data/db_platform_web.dart';
import 'data/store.dart';
import 'screens/home_screen.dart';
import 'strings.dart';
import 'theme.dart';
import 'widgets/intro.dart';
import 'widgets/web_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpDatabase();
  await _start();
}

Future<void> _start() async {
  try {
    runApp(SmartStoreApp(store: await Store.open()));
  } catch (error, stack) {
    debugPrint('$error\n$stack');
    runApp(const _StartFailed(retry: _start));
  }
}

class _StartFailed extends StatelessWidget {
  const _StartFailed({required this.retry});

  final Future<void> Function() retry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(S.startFailed, style: itemStyle),
              const SizedBox(height: 12),
              FilledButton(onPressed: retry, child: const Text(S.retry)),
            ],
          ),
        ),
      ),
    );
  }
}

class SmartStoreApp extends StatelessWidget {
  const SmartStoreApp({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Store',
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Тёмные значки в строке состояния на светлом фоне.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarColor: C.card,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: kIsWeb ? WebFrame(child: child!) : child!,
      ),
      home: Intro(child: HomeScreen(store: store)),
    );
  }
}
