import io
import re
import sys

BACKSLASH = chr(92)
QUOTES = ('"', "'", '`')


def find_calls(src, name):
    out = []
    for m in re.finditer(re.escape(name) + r'\(', src):
        i = m.end() - 1
        depth = 0
        j = i
        in_str = None
        while j < len(src):
            ch = src[j]
            if in_str:
                if ch == BACKSLASH:
                    j += 2
                    continue
                if ch == in_str:
                    in_str = None
            elif ch in QUOTES:
                in_str = ch
            elif ch == '(':
                depth += 1
            elif ch == ')':
                depth -= 1
                if depth == 0:
                    break
            j += 1
        out.append((m.start(), j, src[m.end():j]))
    return out


def split_args(body):
    args = []
    depth = 0
    in_str = None
    cur = []
    i = 0
    while i < len(body):
        ch = body[i]
        if in_str:
            cur.append(ch)
            if ch == BACKSLASH:
                cur.append(body[i + 1])
                i += 2
                continue
            if ch == in_str:
                in_str = None
        elif ch in QUOTES:
            in_str = ch
            cur.append(ch)
        elif ch in '([{':
            depth += 1
            cur.append(ch)
        elif ch in ')]}':
            depth -= 1
            cur.append(ch)
        elif ch == ',' and depth == 0:
            args.append(''.join(cur).strip())
            cur = []
        else:
            cur.append(ch)
        i += 1
    tail = ''.join(cur).strip()
    if tail:
        args.append(tail)
    return args


path = sys.argv[1] if len(sys.argv) > 1 else 'lib/features/settings/settings_screen.dart'
src = io.open(path, encoding='utf-8').read()
for (start, _end, body) in find_calls(src, 'CupertinoListTile'):
    args = split_args(body)
    names = []
    for a in args:
        head = a.split(':', 1)[0]
        if ':' in a and '\n' not in head:
            names.append(head.strip())
        else:
            names.append('<positional>')
    line = src.count('\n', 0, start) + 1
    print(line, names)
