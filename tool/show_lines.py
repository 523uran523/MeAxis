import io
import sys

# Usage: python tool/show_lines.py <path> <start> <end>
path = sys.argv[1]
start = int(sys.argv[2])
end = int(sys.argv[3])
lines = io.open(path, encoding='utf-8').read().split('\n')
out = []
for i in range(start - 1, min(end, len(lines))):
    out.append('%d|%s' % (i + 1, lines[i]))
io.open('tool/_out.txt', 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
