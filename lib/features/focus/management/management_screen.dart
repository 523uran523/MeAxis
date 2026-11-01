import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';

import '../../../data/models/tag.dart';
import '../../../data/models/habit.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key, this.initialTab = 'projects'});
  final String initialTab;

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  String _tab = 'projects';
  bool _showArchivedHabits = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  Color _hexColor(String hex) {
    var cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 3) {
      cleaned = cleaned.split('').map((c) => '$c$c').join();
    }
    if (cleaned.length != 6 && cleaned.length != 8) {
      return const Color(0xFF007AFF);
    }
    try {
      final value = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
      return Color(int.parse(value, radix: 16));
    } catch (_) {
      return const Color(0xFF007AFF);
    }
  }

  Future<void> _addProject() async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController();
    final usedColors = store.projects
        .map((p) => p.colorHex.toUpperCase())
        .toSet();
    final colorPalette = <String>[
      '#007AFF',
      '#34C759',
      '#AF52DE',
      '#FF9500',
      '#FF3B30',
      '#5856D6',
    ];
    String selectedColor = colorPalette.first;
    for (final color in colorPalette) {
      if (!usedColors.contains(color.toUpperCase())) {
        selectedColor = color;
        break;
      }
    }
    final colors = <String, String>{
      'Небесный': '#007AFF',
      'Зелёный': '#34C759',
      'Оранжевый': '#FF9500',
      'Фиолетовый': '#AF52DE',
      'Красный': '#FF3B30',
      'Серый': '#8E8E93',
    };

    final name = await showCupertinoModalPopup<String?>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Container(
              height: 360,
              color: stateContext.colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Новый проект',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Название',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Цвет',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in colors.entries)
                          GestureDetector(
                            onTap: () =>
                                setState(() => selectedColor = entry.value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(
                                  int.parse(
                                    'FF${entry.value.replaceAll('#', '')}',
                                    radix: 16,
                                  ),
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selectedColor == entry.value
                                      ? const Color(0xFF000000)
                                      : const Color(0x00000000),
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Отмена',
                            onPressed: () => Navigator.of(dc).pop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Создать',
                            onPressed: () =>
                                Navigator.of(dc).pop(controller.text.trim()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (name == null || name.isEmpty) return;
    if (!await Limits.project(context)) return;
    if (!context.mounted) return;
    await store.createProject(name, colorHex: selectedColor);
    if (context.mounted) setState(() {});
  }

  Future<void> _renameProject(String id, String current) async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController(text: current);
    final name = await showCupertinoDialog<String?>(
      context: context,
      builder: (dc) => CupertinoAlertDialog(
        title: const Text('Переименовать проект'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(controller: controller),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dc).pop(),
            child: const Text('Отмена'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dc).pop(controller.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await store.renameProject(id, name);
    if (context.mounted) setState(() {});
  }

  Future<void> _deleteProject(String id) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: 'Удалить проект?',
      message: 'Задачи останутся без проекта.',
      destructive: true,
      confirmLabel: 'Удалить',
    );
    if (!ok) return;
    await store.deleteProject(id);
    if (context.mounted) setState(() {});
  }

  Future<void> _archiveProject(String id, bool value) async {
    final store = context.read<FocusStore>();
    await store.archiveProject(id, value);
    if (context.mounted) setState(() {});
  }

  Future<void> _mergeProject(String sourceId, String sourceName) async {
    final store = context.read<FocusStore>();
    final candidates = store.projects
        .where((p) => p.id != sourceId && !p.archived)
        .toList();
    if (candidates.isEmpty) {
      await showAppAlert(
        context,
        title: 'Нет целевого проекта',
        message: 'Создайте или выберите другой проект.',
      );
      return;
    }
    String targetId = candidates.first.id;
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) => Container(
        height: 300,
        color: dc.colors.card,
        child: Column(
          children: [
            CupertinoPicker(
              itemExtent: 32,
              onSelectedItemChanged: (i) => targetId = candidates[i].id,
              children: candidates
                  .map((p) => Center(child: Text(p.name)))
                  .toList(),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Отмена',
                      onPressed: () => Navigator.of(dc).pop(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Объединить',
                      onPressed: () => Navigator.of(dc).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final confirm = await showAppConfirm(
      context,
      title: 'Объединить проекты?',
      message:
          'Все задачи из "$sourceName" перейдут в выбранный проект, а "$sourceName" будет удалён.',
      confirmLabel: 'Объединить',
    );
    if (!confirm) return;
    await store.mergeProjects(sourceId, targetId);
    if (context.mounted) setState(() {});
  }

  Future<void> _addTag() async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController();
    const palette = <String, String>{
      'Небесный': '#007AFF',
      'Зелёный': '#34C759',
      'Оранжевый': '#FF9500',
      'Фиолетовый': '#AF52DE',
      'Красный': '#FF3B30',
      'Серый': '#8E8E93',
    };
    String selectedColor = palette.values.first;
    bool saved = false;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Container(
              height: 360,
              color: stateContext.colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Новый тег',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Название',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Цвет',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in palette.entries)
                          GestureDetector(
                            onTap: () =>
                                setState(() => selectedColor = entry.value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(
                                  int.parse(
                                    'FF${entry.value.replaceAll('#', '')}',
                                    radix: 16,
                                  ),
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selectedColor == entry.value
                                      ? const Color(0xFF000000)
                                      : const Color(0x00000000),
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Отмена',
                            onPressed: () => Navigator.of(dc).pop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Создать',
                            onPressed: () {
                              saved = true;
                              Navigator.of(dc).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!saved) return;
    final name = controller.text.trim();
    if (name.isEmpty) return;
    if (!context.mounted) return;
    await store.createTag(name, colorHex: selectedColor);
    if (context.mounted) setState(() {});
  }

  Future<void> _editTag(Tag tag) async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController(text: tag.name);
    const palette = <String, String>{
      'Небесный': '#007AFF',
      'Зелёный': '#34C759',
      'Оранжевый': '#FF9500',
      'Фиолетовый': '#AF52DE',
      'Красный': '#FF3B30',
      'Серый': '#8E8E93',
    };
    String selectedColor = tag.colorHex;
    if (!palette.values.contains(selectedColor.toUpperCase())) {
      selectedColor = palette.values.first;
    }
    bool saved = false;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Container(
              height: 360,
              color: stateContext.colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Редактировать тег',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Название',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Цвет',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in palette.entries)
                          GestureDetector(
                            onTap: () =>
                                setState(() => selectedColor = entry.value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(
                                  int.parse(
                                    'FF${entry.value.replaceAll('#', '')}',
                                    radix: 16,
                                  ),
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      selectedColor.toUpperCase() ==
                                          entry.value.toUpperCase()
                                      ? const Color(0xFF000000)
                                      : const Color(0x00000000),
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Отмена',
                            onPressed: () => Navigator.of(dc).pop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Сохранить',
                            onPressed: () {
                              saved = true;
                              Navigator.of(dc).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!saved) return;
    final name = controller.text.trim();
    if (name.isEmpty) return;
    if (!context.mounted) return;
    await store.updateTag(tag.id, name, colorHex: selectedColor);
    if (context.mounted) setState(() {});
  }

  Future<void> _deleteTag(String id) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: 'Удалить тег?',
      message: 'Тег исчезнет из всех задач.',
      destructive: true,
      confirmLabel: 'Удалить',
    );
    if (!ok) return;
    await store.deleteTag(id);
    if (context.mounted) setState(() {});
  }

  Future<void> _addHabit() async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController();
    const palette = <String, String>{
      'Небесный': '#007AFF',
      'Зелёный': '#34C759',
      'Оранжевый': '#FF9500',
      'Фиолетовый': '#AF52DE',
      'Красный': '#FF3B30',
      'Серый': '#8E8E93',
    };
    String selectedColor = palette.values.first;
    bool saved = false;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Container(
              height: 360,
              color: stateContext.colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Новая привычка',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Название',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Цвет',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in palette.entries)
                          GestureDetector(
                            onTap: () =>
                                setState(() => selectedColor = entry.value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(
                                  int.parse(
                                    'FF${entry.value.replaceAll('#', '')}',
                                    radix: 16,
                                  ),
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selectedColor == entry.value
                                      ? const Color(0xFF000000)
                                      : const Color(0x00000000),
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Отмена',
                            onPressed: () => Navigator.of(dc).pop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Добавить',
                            onPressed: () {
                              saved = true;
                              Navigator.of(dc).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!saved) return;
    final title = controller.text.trim();
    if (title.isEmpty) return;
    if (!context.mounted) return;
    if (!await Limits.habit(context)) return;
    if (!context.mounted) return;
    await store.createHabit(title, colorHex: selectedColor);
    if (context.mounted) setState(() {});
  }

  Future<void> _editHabit(Habit habit) async {
    final store = context.read<FocusStore>();
    final controller = TextEditingController(text: habit.title);
    const palette = <String, String>{
      'Небесный': '#007AFF',
      'Зелёный': '#34C759',
      'Оранжевый': '#FF9500',
      'Фиолетовый': '#AF52DE',
      'Красный': '#FF3B30',
      'Серый': '#8E8E93',
    };
    String selectedColor = habit.colorHex;
    if (!palette.values.any(
      (c) => c.toUpperCase() == selectedColor.toUpperCase(),
    )) {
      selectedColor = palette.values.first;
    }
    bool saved = false;
    await showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (dc) {
        return StatefulBuilder(
          builder: (stateContext, setState) {
            return Container(
              height: 360,
              color: stateContext.colors.card,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Редактировать привычку',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: controller,
                      placeholder: 'Название',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Цвет',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in palette.entries)
                          GestureDetector(
                            onTap: () =>
                                setState(() => selectedColor = entry.value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(
                                  int.parse(
                                    'FF${entry.value.replaceAll('#', '')}',
                                    radix: 16,
                                  ),
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      selectedColor.toUpperCase() ==
                                          entry.value.toUpperCase()
                                      ? const Color(0xFF000000)
                                      : const Color(0x00000000),
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Отмена',
                            onPressed: () => Navigator.of(dc).pop(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Сохранить',
                            onPressed: () {
                              saved = true;
                              Navigator.of(dc).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!saved) return;
    final title = controller.text.trim();
    if (title.isEmpty) return;
    if (!context.mounted) return;
    await store.updateHabit(habit.id, title: title, colorHex: selectedColor);
    if (context.mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Органайзер')),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: _tab,
              onValueChanged: (v) => setState(() => _tab = v ?? 'projects'),
              children: const {
                'projects': Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text('Проекты'),
                ),
                'tags': Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text('Теги'),
                ),
                'habits': Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text('Привычки'),
                ),
                'trash': Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text('Корзина'),
                ),
              },
            ),
          ),
          Expanded(
            child: _tab == 'projects'
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      ...store.projects.map(
                        (p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: _hexColor(p.colorHex),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    p.archived ? '${p.name} (архив)' : p.name,
                                    style: TextStyle(
                                      color: p.archived
                                          ? colors.secondaryLabel
                                          : colors.label,
                                    ),
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _renameProject(p.id, p.name),
                                  child: const Icon(
                                    CupertinoIcons.pencil,
                                    size: 18,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _mergeProject(p.id, p.name),
                                  child: const Icon(
                                    CupertinoIcons.arrow_merge,
                                    size: 18,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () =>
                                      _archiveProject(p.id, !p.archived),
                                  child: Icon(
                                    p.archived
                                        ? CupertinoIcons.arrow_up_circle
                                        : CupertinoIcons.archivebox,
                                    size: 18,
                                    color: colors.accent,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _deleteProject(p.id),
                                  child: Icon(
                                    CupertinoIcons.trash,
                                    size: 18,
                                    color: colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (store.projects.isEmpty)
                        EmptyState(
                          title: 'Нет проектов',
                          message: 'Создайте первый проект для задач.',
                          actions: [
                            SecondaryButton(
                              label: 'Добавить проект',
                              icon: CupertinoIcons.plus,
                              onPressed: _addProject,
                            ),
                          ],
                        )
                      else
                        SecondaryButton(
                          label: 'Добавить проект',
                          icon: CupertinoIcons.plus,
                          onPressed: _addProject,
                        ),
                    ],
                  )
                : _tab == 'habits'
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      if (store.archivedHabits.isNotEmpty)
                        SecondaryButton(
                          label: _showArchivedHabits
                              ? 'Скрыть архив (${store.archivedHabits.length})'
                              : 'Показать архив (${store.archivedHabits.length})',
                          icon: _showArchivedHabits
                              ? CupertinoIcons.eye_slash
                              : CupertinoIcons.eye,
                          onPressed: () => setState(
                            () => _showArchivedHabits = !_showArchivedHabits,
                          ),
                        ),
                      if (store.archivedHabits.isNotEmpty)
                        const SizedBox(height: 8),
                      ...((_showArchivedHabits ? store.allHabits : store.habits)
                          .map(
                            (h) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(child: Text(h.title)),
                                        if (h.archived)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            child: Text(
                                              'Архив',
                                              style: TextStyle(
                                                color: context
                                                    .colors
                                                    .secondaryLabel,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        _HabitStreak(habitId: h.id),
                                        const SizedBox(width: 4),
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          child: const Icon(
                                            CupertinoIcons.pencil,
                                            size: 18,
                                          ),
                                          onPressed: () => _editHabit(h),
                                        ),
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          child: Icon(
                                            h.archived
                                                ? CupertinoIcons.arrow_up_circle
                                                : CupertinoIcons.archivebox,
                                            size: 18,
                                          ),
                                          onPressed: () async {
                                            await store.archiveHabit(
                                              h.id,
                                              !h.archived,
                                            );
                                            if (context.mounted)
                                              setState(() {});
                                          },
                                        ),
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          child: Icon(
                                            CupertinoIcons.trash,
                                            size: 18,
                                            color: context.colors.red,
                                          ),
                                          onPressed: () async {
                                            final ok = await showAppConfirm(
                                              context,
                                              title: 'Удалить привычку?',
                                              message: 'Привычка и её отметки будут удалены.',
                                              destructive: true,
                                              confirmLabel: 'Удалить',
                                            );
                                            if (!ok) return;
                                            await store.deleteHabit(h.id);
                                            if (context.mounted)
                                              setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: List.generate(7, (index) {
                                        final day = DateTime.now().subtract(
                                          Duration(days: 6 - index),
                                        );
                                        final checked = store
                                            .habitCheckinsSync(h.id)
                                            .contains(
                                              DateTime.utc(
                                                day.year,
                                                day.month,
                                                day.day,
                                              ).millisecondsSinceEpoch,
                                            );
                                        return Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 2,
                                            ),
                                            child: CupertinoButton(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 4,
                                                  ),
                                              color: checked
                                                  ? context.colors.accent
                                                  : context.colors.cardElevated,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              onPressed: () async {
                                                await store.toggleHabitCheckin(
                                                  h.id,
                                                  day,
                                                );
                                                if (context.mounted) {
                                                  setState(() {});
                                                }
                                              },
                                              child: Text(
                                                '${day.day}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: checked
                                                      ? const Color(0xFFFFFFFF)
                                                      : context.colors.label,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )),
                      if (store.habits.isEmpty && !_showArchivedHabits)
                        const EmptyState(
                          title: 'Нет привычек',
                          message: 'Создайте привычку и отмечайте прогресс.',
                        ),
                      SecondaryButton(
                        label: 'Добавить привычку',
                        icon: CupertinoIcons.plus,
                        onPressed: _addHabit,
                      ),
                    ],
                  )
                : _tab == 'tags'
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      ...store.tags.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: _hexColor(t.colorHex),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(child: Text(t.name)),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _editTag(t),
                                  child: const Icon(
                                    CupertinoIcons.pencil,
                                    size: 18,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _deleteTag(t.id),
                                  child: Icon(
                                    CupertinoIcons.trash,
                                    size: 18,
                                    color: colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (store.tags.isEmpty)
                        EmptyState(
                          title: 'Нет тегов',
                          message: 'Создайте тег для группировки задач.',
                          actions: [
                            SecondaryButton(
                              label: 'Добавить тег',
                              icon: CupertinoIcons.plus,
                              onPressed: _addTag,
                            ),
                          ],
                        )
                      else
                        SecondaryButton(
                          label: 'Добавить тег',
                          icon: CupertinoIcons.plus,
                          onPressed: _addTag,
                        ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      ...store.trashedTasks.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            child: Row(
                              children: [
                                Expanded(child: Text(t.title)),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () async {
                                    await store.restoreTask(t.id);
                                    if (context.mounted) setState(() {});
                                  },
                                  child: const Text('Восстановить'),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () async {
                                    final ok = await showAppConfirm(
                                      context,
                                      title: 'Удалить навсегда?',
                                      message: 'Задача будет удалена без возможности восстановления.',
                                      destructive: true,
                                      confirmLabel: 'Удалить',
                                    );
                                    if (!ok) return;
                                    await store.purgeTask(t.id);
                                    if (context.mounted) setState(() {});
                                  },
                                  child: Icon(
                                    CupertinoIcons.trash_fill,
                                    size: 18,
                                    color: colors.red,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () async {
                                    final ok = await showAppConfirm(
                                      context,
                                      title: 'Удалить навсегда?',
                                      message: 'Действие нельзя отменить.',
                                      destructive: true,
                                      confirmLabel: 'Удалить',
                                    );
                                    if (!ok) return;
                                    await store.purgeTask(t.id);
                                    if (context.mounted) setState(() {});
                                  },
                                  child: Icon(
                                    CupertinoIcons.trash,
                                    size: 18,
                                    color: colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (store.trashedTasks.isEmpty)
                        EmptyState(
                          title: 'Корзина пуста',
                          message:
                              'Удаленные задачи будут храниться здесь 30 дней.',
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _HabitStreak extends StatelessWidget {
  const _HabitStreak({required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context) {
    final store = context.read<FocusStore>();
    return FutureBuilder<int>(
      future: store.habitStreak(habitId),
      builder: (context, snapshot) {
        final streak = snapshot.data ?? 0;
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Text(
            '$streak д',
            style: TextStyle(
              color: context.colors.secondaryLabel,
              fontSize: 12,
            ),
          ),
        );
      },
    );
  }
}
