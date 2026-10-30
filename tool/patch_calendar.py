from pathlib import Path

path = Path("lib/features/meaxis/finance_calendar_screen.dart")

with path.open("r", encoding="utf-8", newline="") as f:
    raw = f.read()

assert "\r\n" in raw, "expected CRLF line endings"
original = raw.replace("\r\n", "\n")
text = original

# A) Imports
old = "import '../recurring/recurring_screen.dart';\n"
new = old + "import '../loans/debts_screen.dart';\nimport '../goals/goals_screen.dart';\n"
assert text.count(old) == 1, "recurring import anchor not unique"
text = text.replace(old, new, 1)

# C) Events for debts and goals after focus tasks loop
old = """    for (final task in focus.tasks) {
      final deadline = task.deadlineAt;
      if (deadline == null) continue;
      final day = _dayKey(deadline);
      events.putIfAbsent(day, () => []).add(_CalendarEvent(
            title: task.title,
            subtitle: 'Задача',
            amountMinor: 0,
            icon: CupertinoIcons.checkmark_square,
            color: context.colors.accent,
            isMoney: false,
            taskId: task.id,
          ));
    }
"""
new = old + """
    for (final debt in finance.debts) {
      if (debt.remainingMinor <= 0 || debt.dueDate == null) continue;
      final day = _dayKey(debt.dueDate!);
      events.putIfAbsent(day, () => []).add(_CalendarEvent(
            title: debt.title,
            subtitle: formatMoney(debt.remainingMinor),
            amountMinor: debt.remainingMinor,
            icon: CupertinoIcons.money_dollar,
            color: context.colors.red,
            isMoney: true,
            debtId: debt.id,
          ));
    }
    for (final goal in finance.goals) {
      if (goal.dueDate == null) continue;
      final day = _dayKey(goal.dueDate!);
      events.putIfAbsent(day, () => []).add(_CalendarEvent(
            title: goal.title,
            subtitle: 'Цель',
            amountMinor: 0,
            icon: CupertinoIcons.flag,
            color: context.colors.accent,
            isMoney: false,
            goalId: goal.id,
          ));
    }
"""
assert text.count(old) == 1, "task loop anchor not unique"
text = text.replace(old, new, 1)

# B) Constructor fields
old = """    this.amountMinor = 0,
    this.taskId,
    this.recurringPaymentId,
  });"""
new = """    this.amountMinor = 0,
    this.taskId,
    this.recurringPaymentId,
    this.debtId,
    this.goalId,
  });"""
assert text.count(old) == 1, "constructor anchor not unique"
text = text.replace(old, new, 1)

# B) Final fields
old = """  final String? taskId;
  final String? recurringPaymentId;
}"""
new = """  final String? taskId;
  final String? recurringPaymentId;
  final String? debtId;
  final String? goalId;
}"""
assert text.count(old) == 1, "fields anchor not unique"
text = text.replace(old, new, 1)

# D) onTap
old = """                                if (e.taskId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => TaskDetailScreen(taskId: e.taskId!)));
                                } else if (e.recurringPaymentId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const RecurringScreen()));
                                }
"""
new = """                                if (e.taskId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => TaskDetailScreen(taskId: e.taskId!)));
                                } else if (e.recurringPaymentId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const RecurringScreen()));
                                } else if (e.debtId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const DebtsScreen()));
                                } else if (e.goalId != null) {
                                  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const GoalsScreen()));
                                }
"""
assert text.count(old) == 1, "onTap anchor not unique"
text = text.replace(old, new, 1)

assert text != original, "no changes produced"

# Single write
with path.open("w", encoding="utf-8", newline="") as f:
    f.write(text.replace("\n", "\r\n"))

print("patch_calendar.py: done")
