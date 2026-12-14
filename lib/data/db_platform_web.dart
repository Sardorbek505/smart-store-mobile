import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// В браузере SQLite работает через WebAssembly, данные лежат в IndexedDB.
void setUpDatabase() => databaseFactory = databaseFactoryFfiWebNoWebWorker;
