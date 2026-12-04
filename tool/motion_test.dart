// Кадры для GIF без эмулятора:
//   flutter test tool/motion_test.dart --update-goldens && python tool/gif.py out.gif
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_store_mobile/data/database.dart';
import 'package:smart_store_mobile/data/store.dart';
import 'package:smart_store_mobile/main.dart';
import 'package:smart_store_mobile/strings.dart';
import 'package:smart_store_mobile/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const step = Duration(milliseconds: 60);

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await (FontLoader(
      fontName,
    )..addFont(rootBundle.load('assets/fonts/GolosText.ttf'))).load();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ).readAsBytesSync();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });

  testWidgets('заставка', (tester) async {
    tester.view.physicalSize = const Size(390, 845);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    debugDisableShadows = false;
    final store = (await tester.runAsync(() async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await createSchema(db);
      await seedDemo(db, DateTime.now());
      final store = Store(db);
      await store.reload();
      return store;
    }))!;
    await tester.pumpWidget(SmartStoreApp(store: store));
    for (var i = 0; i < 48; i++) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../build/intro/${i.toString().padLeft(3, '0')}.png'),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    debugDisableShadows = true;
  });

  testWidgets('кадры', (tester) async {
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(390, 845);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    final store = (await tester.runAsync(() async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await createSchema(db);
      await seedDemo(db, DateTime.now());
      final store = Store(db);
      await store.reload();
      return store;
    }))!;
    await tester.pumpWidget(SmartStoreApp(store: store));
    await tester.pumpAndSettle();

    var n = 0;
    Future<void> record(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(step);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../build/motion/${(n++).toString().padLeft(3, '0')}.png',
          ),
        );
      }
    }

    Future<void> tap(Finder f) => tester.tap(f.hitTestable().first);

    await record(8);
    await tap(find.byTooltip(S.toCart));
    await record(12);
    await tap(find.byTooltip(S.addOne));
    await record(10);
    await tap(find.byIcon(Icons.shopping_bag_outlined).last);
    await record(10);
    await tap(find.text(S.onDebt));
    await record(8);
    await tap(find.text(S.cash));
    await record(8);

    // Свайп по частям, чтобы было видно след за кругом.
    final finger = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.arrow_forward)),
    );
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(26, 0));
      await record(1);
    }
    await finger.up();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await record(46);
    await tap(find.byIcon(Icons.bar_chart).last);
    await record(14);

    await tester.drag(
      find.byType(Scrollable).hitTestable().first,
      const Offset(0, -380),
    );
    await tester.pumpAndSettle();
    await record(4);
    await tap(find.text(S.days30));
    await record(14);
    await tap(find.text(S.days7));
    await record(12);

    await tap(find.byIcon(Icons.inventory_2_outlined).last);
    await record(8);
    final pull = await tester.startGesture(const Offset(200, 300));
    for (var i = 0; i < 12; i++) {
      await pull.moveBy(const Offset(0, 22));
      await record(1);
    }
    await pull.up();
    await record(10);
    debugDisableShadows = true;
  });
}
