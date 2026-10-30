from pathlib import Path

ROOT = Path(".")

# --- 1. TransactionsScreen: accept/apply initial category filter (robust) ---
ts_path = ROOT / "lib/features/transactions/transactions_screen.dart"
with ts_path.open("r", encoding="utf-8", newline="") as f:
    raw = f.read()
assert "\r\n" in raw, "expected CRLF line endings"
original = raw.replace("\r\n", "\n")
text = original

# Ensure constructor accepts initialCategoryFilter (idempotent).
old_ctor = "  const TransactionsScreen({super.key});\n"
new_ctor = "  const TransactionsScreen({super.key, this.initialCategoryFilter});\n"
if old_ctor in text:
    assert text.count(old_ctor) == 1, "constructor anchor not unique"
    text = text.replace(old_ctor, new_ctor, 1)
else:
    assert "const TransactionsScreen({super.key, this.initialCategoryFilter});" in text, \
        "constructor change missing"

# Ensure field declaration.
old_field = "class TransactionsScreen extends StatefulWidget {\n  const TransactionsScreen({super.key, this.initialCategoryFilter});\n"
new_field = old_field + "  final String? initialCategoryFilter;\n"
if "  final String? initialCategoryFilter;\n" not in text:
    assert text.count(old_field) == 1, "class/constructor anchor not unique"
    text = text.replace(old_field, new_field, 1)

# initState applies initial filter.
old_init = """  @override
  void initState() {
    super.initState();
  }
"""
# Not present in baseline; handle both cases via direct insertion below only if needed.
# We assert the existing initState with assignment is present OR insert it.
anchor_init = "class _TransactionsScreenState extends State<TransactionsScreen> {\n"
assert anchor_init in text, "state class anchor missing"
if "void initState()" not in text:
    new_init_block = anchor_init + """  @override
  void initState() {
    super.initState();
    final initial = widget.initialCategoryFilter;
    if (initial != null && initial.isNotEmpty) _categoryFilter = initial;
  }

"""
    text = text.replace(anchor_init, new_init_block, 1)
else:
    old_assign = "    if (initial != null) _categoryFilter = initial;"
    new_assign = "    if (initial != null && initial.isNotEmpty) _categoryFilter = initial;"
    if old_assign in text:
        assert text.count(old_assign) == 1, "init assignment anchor not unique"
        text = text.replace(old_assign, new_assign, 1)

# Add sentinel for uncategorized expenses (robust drill-down).
anchor_state = "class _TransactionsScreenState extends State<TransactionsScreen> {\n"
assert anchor_state in text
if "static const String _uncategorizedFilter" not in text:
    assert text.count(anchor_state) == 1, "state class anchor not unique"
    text = text.replace(
        anchor_state,
        anchor_state + "  static const String _uncategorizedFilter = 'uncategorized';\n",
        1,
    )

# Robust category filtering: supports 'uncategorized' sentinel from Reports.
old_filter = """      if (_categoryFilter != null && t.categoryId != _categoryFilter)
        return false;"""
new_filter = """      if (_categoryFilter == _uncategorizedFilter) {
        if (t.categoryId != null && t.categoryId != _uncategorizedFilter) {
          return false;
        }
      } else if (_categoryFilter != null && t.categoryId != _categoryFilter) {
        return false;
      }"""
if old_filter in text:
    assert text.count(old_filter) == 1, "category filter anchor not unique"
    text = text.replace(old_filter, new_filter, 1)
else:
    assert "if (_categoryFilter == _uncategorizedFilter)" in text, "category filter change missing"

# Label for uncategorized sentinel in filter button.
old_label = """                      _categoryFilter == null
                          ? 'Все категории'
                          : store.categoryById(_categoryFilter!)?.name ??
                                'Категория',"""
new_label = """                      _categoryFilter == null
                          ? 'Все категории'
                          : _categoryFilter == _uncategorizedFilter
                          ? 'Без категории'
                          : (store.categoryById(_categoryFilter!)?.name ??
                                'Категория'),"""
if old_label in text:
    assert text.count(old_label) == 1, "category label anchor not unique"
    text = text.replace(old_label, new_label, 1)
else:
    assert "Без категории" in text and "_uncategorizedFilter" in text, "label change missing"

assert text != original, "no changes produced for transactions_screen.dart"

# --- 2. ReportsScreen: top category cards tappable ---
rep_path = ROOT / "lib/features/reports/reports_screen.dart"
with rep_path.open("r", encoding="utf-8", newline="") as f:
    raw = f.read()
assert "\r\n" in raw, "expected CRLF line endings"
original_rep = raw.replace("\r\n", "\n")
text_rep = original_rep

# Ensure import of TransactionsScreen.
imp = "import '../transactions/transactions_screen.dart';\n"
if imp not in text_rep:
    anchor_imp = "import '../budgets/budgets_screen.dart';\n"
    assert anchor_imp in text_rep and text_rep.count(anchor_imp) == 1
    text_rep = text_rep.replace(anchor_imp, anchor_imp + imp, 1)
assert imp in text_rep, "TransactionsScreen import missing"

old_card = """          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: cat == null
                  ? null
                  : () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) =>
                            TransactionsScreen(initialCategoryFilter: e.key),
                      ),
                    ),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          cat?.name ?? 'Без категории',
                          style: TextStyle(color: colors.label),
                        ),
                        Text(
                          '${formatMoney(e.value)} · ${(pct * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: colors.secondaryLabel,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ProgressBar(
                      value: pct,
                      color: Color(cat?.color ?? 0xFF8E8E93),
                    ),
                  ],
                ),
              ),
            ),
          );"""
new_card = """          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) =>
                      TransactionsScreen(initialCategoryFilter: e.key),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cat?.name ?? 'Без категории',
                        style: TextStyle(color: colors.label),
                      ),
                      Text(
                        '${formatMoney(e.value)} · ${(pct * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(
                    value: pct,
                    color: Color(cat?.color ?? 0xFF8E8E93),
                  ),
                ],
              ),
            ),
          );"""
assert text_rep.count(old_card) == 1, "report card anchor not unique or already changed"
text_rep = text_rep.replace(old_card, new_card, 1)

assert text_rep != original_rep, "no changes produced for reports_screen.dart"

# Single write per file.
with ts_path.open("w", encoding="utf-8", newline="") as f:
    f.write(text.replace("\n", "\r\n"))
with rep_path.open("w", encoding="utf-8", newline="") as f:
    f.write(text_rep.replace("\n", "\r\n"))

# --- 3. Spec doc (single write) ---
spec_path = ROOT / "docs/specs/2026-11-03-transactions-initial-category-filter.md"
spec_path.parent.mkdir(parents=True, exist_ok=True)
spec_content = """# ТЗ: фильтр операций по начальной категории (drill-down из отчётов)

## Цель
Открыть экран Операции с предустановленным фильтром по категории из карточки
топ-категории отчётов.

## Реализация
- Файл: `lib/features/transactions/transactions_screen.dart`.
  - `TransactionsScreen` принимает `initialCategoryFilter` (nullable `String`).
  - В `initState` значение помещается в `_categoryFilter`, если оно не пусто.
  - Поддержан sentinel `'uncategorized'` (ключ, используемый `FinanceStore.expenseByCategory`):
    фильтруются операции без категории.
- Файл: `lib/features/reports/reports_screen.dart`.
  - Импортирован `TransactionsScreen`.
  - Карточки топ-категорий расходов тапабельны: открывают `TransactionsScreen`
    через `CupertinoPageRoute` с `initialCategoryFilter: e.key`.
  - Неизвестные/архивные категории по-прежнему отображаются с меткой «Без категории».

## Критерии приёмки
- `flutter analyze --no-pub` без новых ошибок.
- Тап по карточке топ-категории открывает экран Операции с установленным фильтром категории.
"""
with spec_path.open("w", encoding="utf-8", newline="\n") as f:
    f.write(spec_content)

print("patch_transactions_report_filter.py: done")