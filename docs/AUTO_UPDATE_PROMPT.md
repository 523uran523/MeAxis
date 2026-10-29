# MeAxis: автообновление через уже развернутый единый сервер

## 0. Статус инфраструктуры

Серверная часть **полностью развёрнута и проверена** на `212.19.134.251`.
Приложению MeAxis ничего настраивать на сервере не нужно.

Базовый URL:
```text
https://kzvk.212-19-134-251.sslip.io:8443
```

Endpoint:
```text
GET /api/updates/check?app_id={app_id}&version_code={current_version_code}
```

APK:
```text
GET /apk/{file.apk}
```

## 1. Идентификаторы приложения

- App ID / packageName: `com.meaxis.app`
- Опубликованная версия: `0.2.0`, versionCode `1`
- SHA-256: `79a96df5ed59c226d82e78618739230eb37b44301ecf4bfd2dc75af036fded6f`
- `min_supported_version_code`: `1`
- Версия проекта: `0.2.0+1`
- Проект: `C:\Users\523ur\Documents\MyProjects\MeAxis`
- Настройки: `lib/features/settings/settings_screen.dart`
- Платформа: Flutter Android

## 2. Задача для клиента

1. Добавить зависимости: `package_info_plus`, `flutter_custom_updater` или `check_app_version`, `http`, `crypto`.
2. Реализовать `UpdateService`:
   - `app_id = packageInfo.packageName`;
   - `currentCode = int.parse(packageInfo.buildNumber)`;
   - GET к единому endpoint, таймауты 5 сек;
   - сравнение только по целым `versionCode`;
   - `current < minSupported` => force update;
   - `current < latest` => доступно обновление;
   - скачивание и установка только после согласия;
   - проверка SHA-256 перед установкой;
   - при несовпадении хеша удалить файл и показать ошибку.
3. Добавить кнопку в настройках с состояниями:
   - «Проверить обновления»
   - «Проверка...»
   - «Обновить до vX.Y.Z»
   - актуально: SnackBar «Установлена актуальная версия»
   - ошибка: «Не удалось проверить обновления»
4. Настроить AndroidManifest и FileProvider.
5. Кешировать ответ на 10–15 минут.
6. Не блокировать приложение.

## 3. AndroidManifest

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />
```

FileProvider:

```xml
<provider
    android:name="androidx.core.content.FileProvider"
    android:authorities="${applicationId}.fileprovider"
    android:exported="false"
    android:grantUriPermissions="true">
  <meta-data
      android:name="android.support.FILE_PROVIDER_PATHS"
      android:resource="@xml/file_paths" />
</provider>
```

`res/xml/file_paths.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <external-cache-path name="updates" path="." />
    <cache-path name="updates_cache" path="." />
</paths>
```

## 4. Пример логики сравнения

```dart
final info = await PackageInfo.fromPlatform();
final currentCode = int.parse(info.buildNumber);
final response = await http.get(Uri.parse(
  'https://kzvk.212-19-134-251.sslip.io:8443/api/updates/check'
  '?app_id=${info.packageName}&version_code=$currentCode',
)).timeout(const Duration(seconds: 5));

final data = jsonDecode(response.body) as Map<String, dynamic>;
final latest = data['latest_version_code'] as int;
final minSupported = data['min_supported_version_code'] as int;
final force = currentCode < minSupported;
final available = currentCode < latest;
```

## 5. Проверка SHA перед установкой

```dart
final digest = sha256.convert(await File(apkPath).readAsBytes()).toString();
if (digest != expectedSha256) {
  await File(apkPath).delete();
  // показать ошибку
}
```

## 6. Заливка новой APK

1. Поднять версию в `pubspec.yaml`, например `0.3.0+2`.
2. Собрать:

```bash
flutter build apk --release
```

3. Скопировать:

```bash
scp build/app/outputs/flutter-apk/app-release.apk \
  root@212.19.134.251:/var/lib/vpn-updates/incoming/meaxis-0.3.0.apk
```

4. Опубликовать:

```bash
ssh root@212.19.134.251 "python3 /opt/vpn-updates/apk-updates.py --publish \
  --app-id com.meaxis.app \
  --apk /var/lib/vpn-updates/incoming/meaxis-0.3.0.apk \
  --version-code 2 \
  --version-name 0.3.0 \
  --min-supported 1 \
  --changelog 'Описание изменений' \
  --apk-name meaxis-v0.3.0.apk"
```

5. Проверить:

```bash
curl "https://kzvk.212-19-134-251.sslip.io:8443/api/updates/check?app_id=com.meaxis.app&version_code=1"
```

## 7. Тестирование

- равные версии => актуальная;
- серверная новее => кнопка обновления;
- `current < min_supported` => force update;
- неверный SHA => удаление и ошибка;
- сервер недоступен => сообщение;
- кеш 10–15 минут.

Сравнивать только `versionCode`.

## 8. Сервер уже проверен

- сервис `vpn-updates` active;
- Caddy проксирует `/api/updates/*` и `/apk/*`;
- MeAxis опубликован с реальным SHA-256;
- enrollment не сломан.

Безопасность: HTTPS only, нет секретов в APK, проверка SHA, FileProvider, rate limit.
## 9. Хранение на сервере

При публикации новой версии сервер автоматически удаляет предыдущий APK того же pp_id. Поэтому на VPS хранится только актуальный APK каждого приложения; старые релизы не накапливаются.