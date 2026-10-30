#!/usr/bin/env python3
import os

path = os.path.join(os.path.dirname(__file__), "..", "lib", "features", "focus", "management", "management_screen.dart")
path = os.path.normpath(path)

with open(path, "r", encoding="utf-8") as f:
    content = f.read()

marker1 = "                : _tab == 'habits'\n"
marker2 = "                : _tab == 'tags'\n"

assert marker1 in content, "marker1 not found"
assert marker2 in content, "marker2 not found"

start = content.index(marker1)
end = content.index(marker2, start)
assert start < end

block = r'''                : _tab == 'habits'
                     ? ListView(
                         padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                         children: [
                           if (store.archivedHabits.isNotEmpty)
                             SecondaryButton(
                               label: _showArchivedHabits
                                   ? 'Скрыть архив (${store.archivedHabits.length})'
                                   : 'Показать архив (${store.archivedHabits.length})',
                               icon: _showArchivedHabits ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                               onPressed: () => setState(() => _showArchivedHabits = !_showArchivedHabits),
                             ),
                           if (store.archivedHabits.isNotEmpty) const SizedBox(height: 8),
                           ...((_showArchivedHabits ? store.allHabits : store.habits).map((h) => Padding(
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
                                               padding: const EdgeInsets.only(right: 8),
                                               child: Text('Архив', style: TextStyle(color: context.colors.secondaryLabel, fontSize: 11)),
                                             ),
                                           _HabitStreak(habitId: h.id),
                                           const SizedBox(width: 4),
                                           CupertinoButton(
                                             padding: EdgeInsets.zero,
                                             child: const Icon(CupertinoIcons.pencil, size: 18),
                                             onPressed: () async {
                                               final controller = TextEditingController(text: h.title);
                                               final title = await showCupertinoDialog<String?>(
                                                 context: context,
                                                 builder: (dc) => CupertinoAlertDialog(
                                                   title: const Text('Переименовать'),
                                                   content: Padding(
                                                     padding: const EdgeInsets.only(top: 12),
                                                     child: CupertinoTextField(controller: controller),
                                                   ),
                                                   actions: [
                                                     CupertinoDialogAction(onPressed: () => Navigator.of(dc).pop(), child: const Text('Отмена')),
                                                     CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.of(dc).pop(controller.text.trim()), child: const Text('OK')),
                                                   ],
                                                 ),
                                               );
                                               if (title == null || title.isEmpty || title == h.title) return;
                                               await store.renameHabit(h.id, title);
                                               if (context.mounted) setState(() {});
                                             },
                                           ),
                                           CupertinoButton(
                                             padding: EdgeInsets.zero,
                                             child: Icon(h.archived ? CupertinoIcons.arrow_up_circle : CupertinoIcons.archivebox, size: 18),
                                             onPressed: () async {
                                               await store.archiveHabit(h.id, !h.archived);
                                               if (context.mounted) setState(() {});
                                             },
                                           ),
                                           CupertinoButton(
                                             padding: EdgeInsets.zero,
                                             child: Icon(CupertinoIcons.trash, size: 18, color: context.colors.red),
                                             onPressed: () async {
                                               final ok = await showAppConfirm(context, title: 'Удалить привычку?', message: 'Привычка и её отметки будут удалены.', destructive: true, confirmLabel: 'Удалить');
                                               if (!ok) return;
                                               await store.deleteHabit(h.id);
                                               if (context.mounted) setState(() {});
                                             },
                                           ),
                                         ],
                                       ),
                                       const SizedBox(height: 8),
                                       Row(
                                         children: List.generate(7, (index) {
                                           final day = DateTime.now().subtract(Duration(days: 6 - index));
                                           final checked = store.habitCheckinsSync(h.id).contains(DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch);
                                           return Expanded(
                                             child: Padding(
                                               padding: const EdgeInsets.symmetric(horizontal: 2),
                                               child: CupertinoButton(
                                                 padding: const EdgeInsets.symmetric(vertical: 4),
                                                 color: checked ? context.colors.accent : context.colors.cardElevated,
                                                 borderRadius: BorderRadius.circular(8),
                                                 onPressed: () async {
                                                   await store.toggleHabitCheckin(h.id, day);
                                                   if (context.mounted) setState(() {});
                                                 },
                                                 child: Text(
                                                   '${day.day}',
                                                   style: TextStyle(
                                                     fontSize: 11,
                                                     color: checked ? const Color(0xFFFFFFFF) : context.colors.label,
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
                               ))),
                           SecondaryButton(
                             label: 'Добавить привычку',
                             icon: CupertinoIcons.plus,
                             onPressed: () async {
                               final controller = TextEditingController();
                               final title = await showCupertinoDialog<String?>(
                                 context: context,
                                 builder: (dc) => CupertinoAlertDialog(
                                   title: const Text('Новая привычка'),
                                   content: Padding(
                                     padding: const EdgeInsets.only(top: 12),
                                     child: CupertinoTextField(controller: controller, placeholder: 'Название'),
                                   ),
                                   actions: [
                                     CupertinoDialogAction(onPressed: () => Navigator.of(dc).pop(), child: const Text('Отмена')),
                                     CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.of(dc).pop(controller.text.trim()), child: const Text('Добавить')),
                                   ],
                                 ),
                               );
                               if (title == null || title.isEmpty) return;
                               if (!await Limits.habit(context)) return;
                               if (!context.mounted) return;
                               await store.createHabit(title);
                               if (context.mounted) setState(() {});
                             },
                           ),
                         ],
                       )
'''

content = content[:start] + block + "\n" + content[end:]
with open(path, "w", encoding="utf-8") as f:
    f.write(content)
print("done")