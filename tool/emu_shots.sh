#!/usr/bin/env bash
# Проходит по экранам на эмуляторе и делает снимки.
# Каждое касание идёт только если сверху наше приложение: эмулятор общий.
cd "$(dirname "$0")/.." && . tool/env.sh
APP=kz.smartstore.smart_store_mobile
S=build/shots
mkdir -p $S

mine() { adb shell dumpsys activity activities | grep -m1 topResumedActivity | grep -q $APP; }
guard() { mine || { echo "СТОП: сверху чужое приложение"; exit 1; }; }
tap() { guard; adb shell input tap "$1" "$2"; sleep "${3:-5}"; }
shot() { guard; adb exec-out screencap -p > "$S/$1.png"; }

adb shell pm clear $APP >/dev/null
adb shell pm grant $APP android.permission.CAMERA
adb shell am start -n $APP/.MainActivity >/dev/null
sleep 25
shot 1
tap 933 640 3          # болгарка в корзину
tap 933 1550 5         # ещё товар
tap 347 2215 6         # вкладка «Продажа»
shot 2
tap 732 2215 6         # «Долги»
shot 4
tap 943 2215 6         # «Отчёт»
shot 5
tap 540 2215 15        # сканер
tap 400 1060 3         # поле штрихкода
guard; adb shell input text 4006381333931; adb shell input keyevent 66; sleep 8
shot 3
echo "готово"
