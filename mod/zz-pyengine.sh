#!/usr/bin/env bash
# zz-pyengine: шаг 1 — подключаем Chaquopy (встроенный CPython для Android) к сборке.
# Пока без самого Python SDK и без Java-моста — только чтобы проверить, что плагин
# встаёт в сборку и не ломает её. Следующим патчем добавим SDK и загрузчик.
set -e

ROOT="build.gradle"
APP="TMessagesProj_App/build.gradle"
SETTINGS="settings.gradle"

# 1. Репозиторий Chaquopy (сам плагин и байткод Python лежат не в mavenCentral/google,
#    а на отдельном сервере chaquo.com) — без этого Gradle не находит артефакт.
if ! grep -q "chaquo.com/maven" "$ROOT"; then
    python3 - "$ROOT" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "        maven { url 'https://developer.huawei.com/repo/' }"
assert old in s, "anchor (huawei maven) not found in root build.gradle"
s = s.replace(old, old + "\n        maven { url 'https://chaquo.com/maven' }", 1)
open(p, "w", encoding="utf-8").write(s)
print("zz-pyengine: chaquo.com/maven добавлен в buildscript-репозитории")
PY
else
    echo "zz-pyengine: репозиторий chaquo.com/maven уже есть, пропускаю"
fi

if ! grep -q "com.chaquo.python:gradle" "$ROOT"; then
    python3 - "$ROOT" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = '        classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:2.1.0"'
assert old in s, "anchor not found in root build.gradle"
s = s.replace(old, old + '\n        classpath "com.chaquo.python:gradle:17.0.2"', 1)
open(p, "w", encoding="utf-8").write(s)
print("zz-pyengine: chaquopy classpath добавлен в корневой build.gradle")
PY
else
    echo "zz-pyengine: classpath уже есть, пропускаю"
fi

# 2. Тот же репозиторий нужен и в общем resolution management (settings.gradle),
#    иначе рантайм-пакеты Python (сама CPython-сборка) не скачаются на этапе приложения.
if [ -f "$SETTINGS" ] && ! grep -q "chaquo.com/maven" "$SETTINGS"; then
    python3 - "$SETTINGS" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "        google()\n        mavenCentral()"
if old in s:
    s = s.replace(old, old + "\n        maven { url 'https://chaquo.com/maven' }", 1)
    open(p, "w", encoding="utf-8").write(s)
    print("zz-pyengine: chaquo.com/maven добавлен в settings.gradle")
else:
    print("zz-pyengine: anchor в settings.gradle не найден, пропускаю (не критично)")
PY
else
    echo "zz-pyengine: settings.gradle уже содержит репозиторий или отсутствует, пропускаю"
fi

if ! grep -q "com.chaquo.python" "$APP"; then
    python3 - "$APP" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "apply plugin: 'com.android.application'"
assert old in s, "anchor not found in TMessagesProj_App/build.gradle"
s = s.replace(old, old + "\napply plugin: 'com.chaquo.python'", 1)
open(p, "w", encoding="utf-8").write(s)
print("zz-pyengine: plugin применён в TMessagesProj_App/build.gradle")
PY
else
    echo "zz-pyengine: plugin уже применён, пропускаю"
fi
