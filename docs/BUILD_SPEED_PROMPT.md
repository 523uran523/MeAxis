# Промпт: ускорение Flutter Android-сборки

Используй этот текст как задачу в другом чате.

```text
Нужно максимально ускорить flutter build apk --release для Flutter-проекта.

Сделай:
1. В android/gradle.properties добавь:
   org.gradle.caching=true
   org.gradle.daemon=true
   org.gradle.parallel=true
   org.gradle.configureondemand=true

2. Не удаляй зависимости без причины, держи Gradle daemon тёплым, не используй flutter clean перед обычной сборкой.

3. Для рабочих проверок используй:
   flutter build apk --release --split-per-abi

   Полный universal APK собирай только перед финальным релизом.

4. В .github/workflows/ci.yml добавь cache для ~/.pub-cache, ~/.gradle/caches, ~/.gradle/wrapper keyed by pubspec.lock и gradle-wrapper.properties. Для Android используй --split-per-abi.

5. Добавь папку проекта (или android/build) в исключения Windows Defender / антивируса.

6. Рекомендуемый цикл:
   flutter pub get
   flutter analyze
   flutter test
   flutter build apk --release --split-per-abi   # рабочая сборка
   flutter build apk --release                   # финальный universal APK перед публикацией

7. Если зависимости уже загружены, допустимо:
   flutter build apk --release --split-per-abi --offline

Ожидаемый результат:
- первая полная сборка может быть долгой;
- повторная сборка с прогретым daemon/кэшем должна быть заметно быстрее (в нашем случае примерно 25-30 с вместо 2-12 минут).
```