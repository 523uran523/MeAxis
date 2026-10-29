# MeAxis — правило артефактов сборки

**ОБЯЗАТЕЛЬНОЕ ПРАВИЛО**

Каждый раз, когда создаётся сборка (debug, release, aab или web):

1. Копировать артефакт в папку `C:\Users\523ur\Documents\MyPro`.
2. Именование: `MeAxis-v<version><-suffix>.<ext>`, например:
   - `MeAxis-v0.2.0-debug.apk`
   - `MeAxis-v0.2.1-release.apk`
3. Никаких путей к `build/app/outputs/...` или экзотических имен — только эта папка и единый шаблон.
4. Для web: `MeAxis-v0.2.1-web.zip`, распакованный путь `build/web`.

Это правило сохраняет консистентность и исключает поиск.

Пример автоматической команды:
```powershell
$dest = "C:\Users\523ur\Documents\MyPro"
$src = "C:\Users\523ur\Documents\MyProjects\MeAxis\build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $src) {
  Copy-Item $src "$dest\MeAxis-v0.2.1-release.apk" -Force
}
```
