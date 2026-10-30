# Transaction Tags

Поддержка тегов в форме операции через текстовое поле (comma-separated), с загрузкой и сохранением.

- Поле состояния: `_tagsController` (TextEditingController) с dispose.
- Инициализация: `_tagsController = TextEditingController(text: t == null ? '' : t.tags.join(', '))`.
- UI: поле `CupertinoTextField` рядом с заметкой, placeholder `'Теги через запятую'`.
- В `_save`: `final tags = _tagsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();`
- Сохранение: `tags: tags.isEmpty ? (widget.transaction?.tags ?? const []) : tags`.
- Разбиение чека сохраняет маркер `tags: const ['split']` для дочерних операций.