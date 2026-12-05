import type {
  Account,
  Budget,
  Loan,
  PlanItem,
  RecurringPayment,
  Transaction,
} from '../types/meaxis';

const CURRENCY_SYMBOLS: Record<string, string> = {
  RUB: '₽',
  USD: '$',
  EUR: '€',
  KZT: '₸',
};

export function currencySymbol(currency = 'RUB'): string {
  return CURRENCY_SYMBOLS[currency] ?? currency;
}

/**
 * Formats integer minor units (e.g. kopeks) using Russian locale rules:
 * - Whole rubles: `124 500 ₽`
 * - With kopeks: `124 500,50 ₽`
 * - Hidden privacy mode: `•••• ₽`
 */
export function formatMoney(
  amountMinor: number,
  currency = 'RUB',
  hidden = false,
  options?: { signed?: boolean; forceDecimals?: boolean }
): string {
  const sym = currencySymbol(currency);
  if (hidden) {
    return `•••• ${sym}`;
  }

  const isNegative = amountMinor < 0;
  const absMinor = Math.abs(Math.round(amountMinor));
  const major = absMinor / 100;
  const hasFraction = absMinor % 100 !== 0;

  const formatted = new Intl.NumberFormat('ru-RU', {
    minimumFractionDigits: hasFraction || options?.forceDecimals ? 2 : 0,
    maximumFractionDigits: hasFraction || options?.forceDecimals ? 2 : 0,
  }).format(major);

  const sign = isNegative ? '−' : options?.signed && absMinor > 0 ? '+' : '';
  return `${sign}${formatted} ${sym}`;
}

/**
 * Safely parses user string (with `,` or `.`, spaces) into integer minor units.
 * Returns null if invalid, <= 0, or overflow.
 */
export function parseAmountInputToMinor(raw: string): number | null {
  const cleaned = raw.trim().replace(/\s+/g, '').replace(',', '.');
  if (!cleaned || !/^\d+(\.\d{1,2})?$/.test(cleaned)) {
    return null;
  }
  const [wholePart, fracPart = ''] = cleaned.split('.');
  const whole = Number.parseInt(wholePart, 10);
  const frac = Number.parseInt(fracPart.padEnd(2, '0'), 10);
  if (!Number.isFinite(whole) || !Number.isFinite(frac)) return null;
  const minor = whole * 100 + frac;
  if (!Number.isSafeInteger(minor) || minor <= 0) return null;
  return minor;
}

export function formatDateRu(isoDate: string): string {
  if (!isoDate || !/^\d{4}-\d{2}-\d{2}$/.test(isoDate)) return isoDate;
  const [y, m, d] = isoDate.split('-');
  return `${d}.${m}.${y}`;
}

export function todayIsoDate(): string {
  const now = new Date();
  const y = now.getFullYear();
  const m = String(now.getMonth() + 1).padStart(2, '0');
  const d = String(now.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function addDaysIsoDate(baseIso: string, days: number): string {
  const [y, m, d] = baseIso.split('-').map(Number);
  const dt = new Date(y, m - 1, d + days);
  return `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(
    dt.getDate()
  ).padStart(2, '0')}`;
}

export interface FreeBalanceBreakdown {
  totalBalanceMinor: number;
  expectedIncomeMinor: number;
  mandatoryObligationsMinor: number;
  freeBalanceMinor: number;
  isSurvivalMode: boolean;
  hasMixedCurrencies: boolean;
  currencies: string[];
}

/**
 * Mirrors lib/core/calculators/free_balance_calculator.dart:
 * Free Balance = Current Balance + Expected Income Until Month End - Mandatory Obligations Until Month End
 */
export function calculateFreeBalance(params: {
  accounts: Account[];
  planItems: PlanItem[];
  recurringPayments: RecurringPayment[];
  monthKey: string;
  todayDate: string;
}): FreeBalanceBreakdown {
  const activeAccounts = params.accounts.filter((a) => !a.isArchived);
  const currencies = Array.from(new Set(activeAccounts.map((a) => a.currency)));
  const hasMixedCurrencies = currencies.length > 1;

  // Sum RUB accounts primarily (or single currency) without silent 1:1 foreign conversion
  const primaryCurrency = currencies.includes('RUB') ? 'RUB' : currencies[0] ?? 'RUB';
  const totalBalanceMinor = activeAccounts
    .filter((a) => a.currency === primaryCurrency)
    .reduce((sum, a) => sum + a.balanceMinor, 0);

  let expectedIncomeMinor = 0;
  let mandatoryObligationsMinor = 0;

  for (const item of params.planItems) {
    if (item.monthKey !== params.monthKey || item.done) continue;
    const remaining = Math.max(0, item.plannedMinor - (item.actualMinor ?? 0));
    if (item.kind === 'income') {
      expectedIncomeMinor += remaining;
    } else if (
      item.kind === 'mandatory' ||
      item.kind === 'categoryLimit' ||
      item.kind === 'saving' ||
      item.kind === 'reserve'
    ) {
      mandatoryObligationsMinor += remaining;
    }
  }

  // Also include active recurring expenses due before month end that aren't duplicated in plan items
  const monthPrefix = params.monthKey;
  for (const rec of params.recurringPayments) {
    if (!rec.active) continue;
    if (rec.nextDate.startsWith(monthPrefix) && rec.nextDate >= params.todayDate) {
      const alreadyInPlan = params.planItems.some(
        (p) =>
          p.monthKey === params.monthKey &&
          p.title.toLowerCase() === rec.title.toLowerCase()
      );
      if (!alreadyInPlan) {
        if (rec.type === 'income') expectedIncomeMinor += rec.amountMinor;
        else mandatoryObligationsMinor += rec.amountMinor;
      }
    }
  }

  const freeBalanceMinor =
    totalBalanceMinor + expectedIncomeMinor - mandatoryObligationsMinor;

  return {
    totalBalanceMinor,
    expectedIncomeMinor,
    mandatoryObligationsMinor,
    freeBalanceMinor,
    isSurvivalMode: freeBalanceMinor < 0,
    hasMixedCurrencies,
    currencies,
  };
}

export interface ForecastPoint {
  days: number;
  targetDate: string;
  projectedBalanceMinor: number;
  expectedIncomeMinor: number;
  expectedExpensesMinor: number;
  events: Array<{ title: string; amountMinor: number; type: 'income' | 'expense'; date: string }>;
}

export function calculateCashflowForecast(params: {
  currentBalanceMinor: number;
  recurringPayments: RecurringPayment[];
  todayDate: string;
  horizons?: number[];
}): ForecastPoint[] {
  const horizons = params.horizons ?? [7, 14, 30];
  return horizons.map((days) => {
    const targetDate = addDaysIsoDate(params.todayDate, days);
    const events: ForecastPoint['events'] = [];
    let expectedIncomeMinor = 0;
    let expectedExpensesMinor = 0;

    for (const rec of params.recurringPayments) {
      if (!rec.active) continue;
      if (rec.nextDate >= params.todayDate && rec.nextDate <= targetDate) {
        events.push({
          title: rec.title,
          amountMinor: rec.amountMinor,
          type: rec.type,
          date: rec.nextDate,
        });
        if (rec.type === 'income') expectedIncomeMinor += rec.amountMinor;
        else expectedExpensesMinor += rec.amountMinor;
      }
    }

    return {
      days,
      targetDate,
      projectedBalanceMinor:
        params.currentBalanceMinor + expectedIncomeMinor - expectedExpensesMinor,
      expectedIncomeMinor,
      expectedExpensesMinor,
      events: events.sort((a, b) => a.date.localeCompare(b.date)),
    };
  });
}

export function computeCategorySpending(
  transactions: Transaction[],
  datePredicate: (date: string) => boolean
): Map<string, number> {
  const map = new Map<string, number>();

  for (const tx of transactions) {
    if (!datePredicate(tx.date)) continue;

    if (tx.type === 'expense') {
      if (tx.splits && tx.splits.length > 0) {
        for (const sp of tx.splits) {
          map.set(sp.category, (map.get(sp.category) ?? 0) + sp.amountMinor);
        }
      } else {
        map.set(tx.category, (map.get(tx.category) ?? 0) + tx.amountMinor);
      }
    } else if (tx.type === 'income' && tx.refundOfTxId) {
      // Refund reduces expense of the linked original category (TZ §6)
      const orig = transactions.find((o) => o.id === tx.refundOfTxId);
      const targetCat = orig?.category ?? tx.category;
      map.set(targetCat, Math.max(0, (map.get(targetCat) ?? 0) - tx.amountMinor));
    }
  }

  return map;
}

export function calculateBudgetSpent(
  budgets: Budget[],
  transactions: Transaction[],
  monthKey: string
): Array<Budget & { spentMinor: number; remainingMinor: number; percent: number }> {
  const categoryMap = computeCategorySpending(transactions, (d) => d.startsWith(monthKey));

  return budgets.map((b) => {
    let spentMinor = 0;
    for (const [cat, amount] of categoryMap.entries()) {
      if (cat.toLowerCase() === b.category.toLowerCase()) {
        spentMinor += amount;
      }
    }
    const remainingMinor = b.limitMinor - spentMinor;
    const percent = b.limitMinor > 0 ? Math.round((spentMinor / b.limitMinor) * 100) : 0;
    return {
      ...b,
      spentMinor,
      remainingMinor,
      percent,
    };
  });
}

export interface LoanScheduleEntry {
  index: number;
  date: string;
  paymentMinor: number;
  principalMinor: number;
  interestMinor: number;
  remainingMinor: number;
}

/**
 * Mirrors lib/core/loan_calculator.dart
 */
export function buildLoanSchedule(loan: Loan): LoanScheduleEntry[] {
  const entries: LoanScheduleEntry[] = [];
  const r = loan.annualRatePercent / 100 / 12;
  const n = Math.max(1, loan.termMonths);
  const baseAnnuity =
    r === 0
      ? Math.round(loan.principalMinor / n)
      : Math.round((loan.principalMinor * r) / (1 - Math.pow(1 + r, -n)));

  let remaining = loan.principalMinor;
  const [sy, sm, sd] = loan.startDate.split('-').map(Number);

  for (let i = 0; i < n && remaining > 0; i++) {
    const interest = Math.round(remaining * r);
    let principalPart: number;
    let payment: number;

    if (loan.scheduleType === 'annuity') {
      payment = i === n - 1 ? remaining + interest : baseAnnuity;
      principalPart = payment - interest;
      if (principalPart > remaining) {
        principalPart = remaining;
        payment = principalPart + interest;
      }
    } else {
      principalPart = Math.round(loan.principalMinor / n);
      if (principalPart > remaining) principalPart = remaining;
      payment = principalPart + interest;
    }

    remaining = Math.max(0, remaining - principalPart);
    const dt = new Date(sy, sm - 1 + i, sd);
    const date = `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(
      dt.getDate()
    ).padStart(2, '0')}`;

    entries.push({
      index: i + 1,
      date,
      paymentMinor: payment,
      principalMinor: principalPart,
      interestMinor: interest,
      remainingMinor: remaining,
    });
  }
  return entries;
}
