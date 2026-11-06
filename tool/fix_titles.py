import io
import re

PATH = 'lib/features/settings/settings_screen.dart'
lines = io.open(PATH, encoding='utf-8').read().split('\n')

# Restore `Text(...)` for the sheet/dialog titles that the migration unwrapped.
pattern = re.compile(r"^(\s*)title: ('[^']*'),$")
allowed = {
    'Сервер обновлений',
    'Парольная фраза',
    'Тема',
    'Интерфейс',
    'Группа настроек',
    'Ключевое слово',
    'Категория',
    'Валюта',
    'Установить PIN',
}
fixed = 0
for i, line in enumerate(lines):
    m = pattern.match(line)
    if not m:
        continue
    text = m.group(2)
    if text[1:-1] in allowed:
        lines[i] = "%stitle: Text(%s)," % (m.group(1), text)
        fixed += 1

io.open(PATH, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
print('fixed', fixed)
