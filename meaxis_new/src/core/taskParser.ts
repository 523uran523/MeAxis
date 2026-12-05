import type { RepeatRule, TaskPriority } from '../types/meaxis';
import { addDaysIsoDate, todayIsoDate } from './money';

export interface ParsedTaskPhrase {
  cleanTitle: string;
  deadlineDate: string | null;
  deadlineTime: string | null;
  priority: TaskPriority | null;
  tags: string[];
  durationMinutes: number | null;
  repeat: RepeatRule | null;
  budgetMinor: number | null;
  hasMatches: boolean;
}

/**
 * TypeScript port of lib/core/task_phrase_parser.dart + TZ §7 enhancements:
 * Extracts Russian relative dates, HH:MM times, priority (!!! / срочно / !!),
 * #tags, duration (`на 30 мин` / `на 2 часа`), repeat rules, and optional RUB amount.
 * Always returns an editable draft — never commits automatically.
 */
export function parseTaskPhrase(raw: string, baseDate = todayIsoDate()): ParsedTaskPhrase {
  const input = raw.trim();
  if (!input) {
    return {
      cleanTitle: '',
      deadlineDate: null,
      deadlineTime: null,
      priority: null,
      tags: [],
      durationMinutes: null,
      repeat: null,
      budgetMinor: null,
      hasMatches: false,
    };
  }

  let working = input;
  const tags: string[] = [];

  // #tags
  const tagRegex = /(?:^|\s)[#@]([A-Za-zА-Яа-яЁё0-9_-]+)/g;
  for (const m of input.matchAll(tagRegex)) {
    if (m[1]) tags.push(m[1]);
  }
  working = working.replace(tagRegex, ' ');

  // Priority
  let priority: TaskPriority | null = null;
  if (/!!!|\bсрочно\b|\burgent\b/i.test(working)) {
    priority = 'urgent';
  } else if (/!!/.test(working)) {
    priority = 'high';
  }
  working = working
    .replace(/!!!/g, ' ')
    .replace(/!!/g, ' ')
    .replace(/\b(срочно|urgent)\b/gi, ' ');

  // Duration: "на 30 мин", "на 2 часа"
  let durationMinutes: number | null = null;
  const durationMatch = working.match(
    /(?:^|\s)на\s+(\d+)\s*(мин(?:ут[аы]?)?|м|час(?:а|ов)?|ч)(?=\s|$)/i
  );
  if (durationMatch) {
    const val = Number.parseInt(durationMatch[1], 10);
    const unit = durationMatch[2].toLowerCase();
    if (Number.isFinite(val) && val > 0) {
      durationMinutes = unit.startsWith('ч') ? val * 60 : val;
    }
    working = working.replace(durationMatch[0], ' ');
  }

  // Repeat rules
  let repeat: RepeatRule | null = null;
  if (/(каждый день|ежедневно)/i.test(working)) {
    repeat = { type: 'daily', interval: 1 };
    working = working.replace(/(каждый день|ежедневно)/gi, ' ');
  } else if (/(по будням|по рабочим дням)/i.test(working)) {
    repeat = { type: 'weekdays', weekdays: [1, 2, 3, 4, 5] };
    working = working.replace(/(по будням|по рабочим дням)/gi, ' ');
  } else if (/(еженедельно|каждую неделю)/i.test(working)) {
    repeat = { type: 'weekly', interval: 1 };
    working = working.replace(/(еженедельно|каждую неделю)/gi, ' ');
  } else if (/(ежемесячно|каждый месяц)/i.test(working)) {
    repeat = { type: 'monthly', interval: 1 };
    working = working.replace(/(ежемесячно|каждый месяц)/gi, ' ');
  } else if (/(ежегодно|каждый год)/i.test(working)) {
    repeat = { type: 'yearly', interval: 1 };
    working = working.replace(/(ежегодно|каждый год)/gi, ' ');
  }

  // Relative date
  let deadlineDate: string | null = null;
  if (/послезавтра/i.test(working)) {
    deadlineDate = addDaysIsoDate(baseDate, 2);
    working = working.replace(/послезавтра/gi, ' ');
  } else if (/завтра/i.test(working)) {
    deadlineDate = addDaysIsoDate(baseDate, 1);
    working = working.replace(/завтра/gi, ' ');
  } else if (/сегодня/i.test(working)) {
    deadlineDate = baseDate;
    working = working.replace(/сегодня/gi, ' ');
  }

  // Time: "в 14:30" or "14:30"
  let deadlineTime: string | null = null;
  const timeMatch = working.match(/(?:^|\s)(?:в\s+)?([01]?\d|2[0-3]):([0-5]\d)(?=\s|$)/i);
  if (timeMatch) {
    deadlineTime = `${timeMatch[1].padStart(2, '0')}:${timeMatch[2]}`;
    working = working.replace(timeMatch[0], ' ');
  }

  // Optional money amount: "4990 ₽" or "1500 руб" or "4990р"
  let budgetMinor: number | null = null;
  const moneyMatch = working.match(/(?:^|\s)(\d+(?:[.,]\d{1,2})?)\s*(?:₽|руб\.?|р\b)/i);
  if (moneyMatch) {
    const num = Number.parseFloat(moneyMatch[1].replace(',', '.'));
    if (Number.isFinite(num) && num > 0) {
      budgetMinor = Math.round(num * 100);
    }
    working = working.replace(moneyMatch[0], ' ');
  }

  const cleanTitle = working.replace(/\s+/g, ' ').trim();
  const hasMatches = Boolean(
    deadlineDate ||
      deadlineTime ||
      priority ||
      tags.length > 0 ||
      durationMinutes ||
      repeat ||
      budgetMinor
  );

  return {
    cleanTitle: cleanTitle || input,
    deadlineDate,
    deadlineTime,
    priority,
    tags,
    durationMinutes,
    repeat,
    budgetMinor,
    hasMatches,
  };
}
