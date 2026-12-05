# Smart Store (мобильный)

[![build](https://github.com/Sardorbek505/smart-store-mobile/actions/workflows/ios.yml/badge.svg)](https://github.com/Sardorbek505/smart-store-mobile/actions/workflows/ios.yml)

Учёт для небольшого магазина инструментов: товары, продажа, сканер штрихкодов,
долги клиентов и отчёт. Flutter, один код для Android и iOS. Работает без
интернета, данные лежат в SQLite на телефоне.

## Запуск

В Git Bash из этой папки:

```bash
. tool/env.sh && flutter run      # нужен телефон или эмулятор
flutter test                      # тесты
flutter build apk --release --split-per-abi
```

Собрано на Flutter 3.50.1 (Dart 3.14).

## iOS

Локально iOS собирается только на Mac, поэтому сборку делает GitHub Actions
(`.github/workflows/ios.yml`): на каждый push идут анализ и тесты, а на
облачном Mac собирается `.ipa` без подписи (лежит в артефактах запуска).
Без подписи он на iPhone не устанавливается: нужна подпись Apple.

## Где что

| Папка | Что внутри |
| --- | --- |
| `lib/data` | база, модели, вся работа с данными (`store.dart`) |
| `lib/screens` | экраны и нижние шторки |
| `lib/widgets` | свои элементы и анимации |
| `lib/theme.dart` | цвета, шкала шрифта, скругления |
| `lib/strings.dart` | все надписи |
| `test` | тесты расчётов, базы и экранов |

## Картинки без эмулятора

```bash
FLUTTER_ROOT=D:/flutter flutter test tool/shots_test.dart --update-goldens
FLUTTER_ROOT=D:/flutter flutter test tool/motion_test.dart --update-goldens
python tool/gif.py out.gif
```

## Чего пока нет

Копии данных и синхронизации между телефонами, входа по паролю, казахского
языка и тёмной темы. Сборка для Android подписана отладочным ключом: для
Google Play нужен свой.
