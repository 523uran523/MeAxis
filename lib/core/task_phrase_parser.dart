// ignore_for_file: experimental_member_use
import 'package:hors/hors.dart';

import '../data/models/task.dart';

class TaskPhraseParseResult {
  const TaskPhraseParseResult({
    required this.title,
    required this.deadlineAt,
    required this.priority,
    required this.tags,
    required this.durationMinutes,
    required this.repeat,
  });

  final String title;
  final DateTime? deadlineAt;
  final TaskPriority priority;
  final List<String> tags;
  final int? durationMinutes;
  final RepeatRule? repeat;
}

class TaskPhraseParser {
  const TaskPhraseParser();

  static final _hors = Hors(
    recognizers: Recognizer.all,
    tokenParsers: TokenParsers.all,
  );

  /// Parses [raw] into a task draft.
  ///
  /// [now] is the reference moment relative to which relative dates
  /// ("сегодня", "завтра", "в пятницу", ...) are resolved. Defaults to
  /// `DateTime.now()`. Pass a fixed value in tests for deterministic results.
  TaskPhraseParseResult parse(String raw, [DateTime? now]) {
    final input = raw.trim();
    if (input.isEmpty) {
      return const TaskPhraseParseResult(
        title: '',
        deadlineAt: null,
        priority: TaskPriority.medium,
        tags: <String>[],
        durationMinutes: null,
        repeat: null,
      );
    }

    String working = input;
    final tags = <String>[];
    final tagRegExp = RegExp(
      r'(?<![A-Za-zА-Яа-я])([#@])([A-Za-zА-Яа-я0-9_-]+)',
      caseSensitive: false,
    );
    for (final match in tagRegExp.allMatches(input)) {
      tags.add(match.group(2)!);
    }
    working = working.replaceAll(tagRegExp, ' ');

    TaskPriority priority = TaskPriority.medium;
    if (RegExp(r'!!!', caseSensitive: false).hasMatch(working) ||
        RegExp(
          r'(?<![A-Za-zА-Яа-я])(срочно|urgent)(?![A-Za-zА-Яа-я])',
          caseSensitive: false,
        ).hasMatch(working)) {
      priority = TaskPriority.urgent;
    } else if (RegExp(r'!!', caseSensitive: false).hasMatch(working)) {
      priority = TaskPriority.high;
    }
    working = working
        .replaceAll('!!!', ' ')
        .replaceAll('!!', ' ')
        .replaceAll('срочно', ' ')
        .replaceAll('urgent', ' ');

    int? durationMinutes;
    final durationRegexp = RegExp(
      r'(?:^|\s)на\s+(\d+)\s*(мин(?:ут(?:ы|а)?)?|м|час(?:а|ов)?|ч)',
      caseSensitive: false,
    );
    final durationMatch = durationRegexp.firstMatch(working);
    if (durationMatch != null) {
      final value = int.tryParse(durationMatch.group(1)!) ?? 0;
      final unit = durationMatch.group(2)!.toLowerCase();
      durationMinutes = unit.startsWith('ч') || unit.startsWith('час')
          ? value * 60
          : value;
      working = working.replaceFirst(durationMatch.group(0)!, ' ');
    }

    RepeatRule? repeat;
    final lowerWorking = working.toLowerCase();
    if (RegExp(
      r'(?<![A-Za-zА-Яа-я])(каждый день|ежедневно)(?![A-Za-zА-Яа-я])',
      caseSensitive: false,
    ).hasMatch(lowerWorking)) {
      repeat = const RepeatRule(type: RepeatType.daily);
      working = working.replaceAll(
        RegExp(
          r'(?<![A-Za-zА-Яа-я])(каждый день|ежедневно)(?![A-Za-zА-Яа-я])',
          caseSensitive: false,
        ),
        ' ',
      );
    } else if (RegExp(
      r'(?<![A-Za-zА-Яа-я])(по будням|по рабочим дням)(?![A-Za-zА-Яа-я])',
      caseSensitive: false,
    ).hasMatch(lowerWorking)) {
      repeat = const RepeatRule(
        type: RepeatType.weekdays,
        weekdays: <int>[1, 2, 3, 4, 5],
      );
      working = working.replaceAll(
        RegExp(
          r'(?<![A-Za-zА-Яа-я])(по будням|по рабочим дням)(?![A-Za-zА-Яа-я])',
          caseSensitive: false,
        ),
        ' ',
      );
    } else if (RegExp(
      r'еженедельно|каждую неделю',
      caseSensitive: false,
    ).hasMatch(lowerWorking)) {
      repeat = const RepeatRule(type: RepeatType.weekly);
      working = working.replaceAll(
        RegExp(r'еженедельно|каждую неделю', caseSensitive: false),
        ' ',
      );
    } else if (RegExp(
      r'ежемесячно|каждый месяц',
      caseSensitive: false,
    ).hasMatch(lowerWorking)) {
      repeat = const RepeatRule(type: RepeatType.monthly);
      working = working.replaceAll(
        RegExp(r'ежемесячно|каждый месяц', caseSensitive: false),
        ' ',
      );
    } else if (RegExp(
      r'(?<![A-Za-zА-Яа-я])ежегодно|каждый год(?![A-Za-zА-Яа-я])',
      caseSensitive: false,
    ).hasMatch(lowerWorking)) {
      repeat = const RepeatRule(type: RepeatType.yearly);
      working = working.replaceAll(
        RegExp(
          r'(?<![A-Za-zА-Яа-я])ежегодно|каждый год(?![A-Za-zА-Яа-я])',
          caseSensitive: false,
        ),
        ' ',
      );
    } else {
      final everyDays = RegExp(
        r'(?<![A-Za-zА-Яа-я])каждые\s+(\d+)\s+дн(?:ей|я|ь)(?![A-Za-zА-Яа-я])',
        caseSensitive: false,
      ).firstMatch(working);
      final everyWeeks = RegExp(
        r'(?<![A-Za-zА-Яа-я])каждые\s+(\d+)\s+недел(?:ь|и|ю)(?![A-Za-zА-Яа-я])',
        caseSensitive: false,
      ).firstMatch(working);
      final everyMonths = RegExp(
        r'(?<![A-Za-zА-Яа-я])каждые\s+(\d+)\s+месяц(?:а|ев|ов)?(?![A-Za-zА-Яа-я])',
        caseSensitive: false,
      ).firstMatch(working);
      if (everyDays != null) {
        repeat = RepeatRule(
          type: RepeatType.everyNDays,
          interval: int.tryParse(everyDays.group(1)!) ?? 1,
        );
        working = working.replaceFirst(everyDays.group(0)!, ' ');
      } else if (everyWeeks != null) {
        repeat = RepeatRule(
          type: RepeatType.everyNWeeks,
          interval: int.tryParse(everyWeeks.group(1)!) ?? 1,
        );
        working = working.replaceFirst(everyWeeks.group(0)!, ' ');
      } else if (everyMonths != null) {
        repeat = RepeatRule(
          type: RepeatType.everyNMonths,
          interval: int.tryParse(everyMonths.group(1)!) ?? 1,
        );
        working = working.replaceFirst(everyMonths.group(0)!, ' ');
      }
    }

    final horsResult = _hors.parse(working.trim(), now);
    DateTime? deadline;
    if (horsResult.tokens.isNotEmpty) {
      deadline = horsResult.tokens.first.date;
    }
    final title = horsResult.textWithoutTokens.trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    return TaskPhraseParseResult(
      title: title.isEmpty ? input : title,
      deadlineAt: deadline,
      priority: priority,
      tags: tags..sort(),
      durationMinutes: durationMinutes,
      repeat: repeat,
    );
  }
}
