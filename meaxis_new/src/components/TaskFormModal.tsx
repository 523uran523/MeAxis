import React, { useEffect, useMemo, useRef, useState } from 'react';
import { Paperclip, Sparkles, Trash2, X } from 'lucide-react';
import { formatMoney, parseAmountInputToMinor } from '../core/money';
import { parseTaskPhrase } from '../core/taskParser';
import { useMeAxis } from '../state/MeAxisContext';
import type { RepeatType, TaskAttachment, TaskKind, TaskPriority } from '../types/meaxis';

export const TaskFormModal: React.FC = () => {
  const { state, taskModal, closeTaskModal, saveTask } = useMeAxis();

  const existingTask = useMemo(
    () => state.tasks.find((t) => t.id === taskModal.editingTaskId) ?? null,
    [state.tasks, taskModal.editingTaskId]
  );

  const [title, setTitle] = useState('');
  const [kind, setKind] = useState<TaskKind>('task');
  const [deadlineDate, setDeadlineDate] = useState('');
  const [deadlineTime, setDeadlineTime] = useState('');
  const [projectId, setProjectId] = useState<string>('');
  const [priority, setPriority] = useState<TaskPriority>('medium');
  const [repeatType, setRepeatType] = useState<RepeatType>('none');
  const [durationMinutes, setDurationMinutes] = useState('');
  const [budgetStr, setBudgetStr] = useState('');
  const [tagsStr, setTagsStr] = useState('');
  const [description, setDescription] = useState('');
  const [attachments, setAttachments] = useState<TaskAttachment[]>([]);
  const [error, setError] = useState<string | null>(null);
  const fileRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (!taskModal.open) return;
    setError(null);
    if (existingTask) {
      setTitle(existingTask.title);
      setKind(existingTask.kind);
      setDeadlineDate(existingTask.deadlineDate ?? '');
      setDeadlineTime(existingTask.deadlineTime ?? '');
      setProjectId(existingTask.projectId ?? '');
      setPriority(existingTask.priority);
      setRepeatType(existingTask.repeat?.type ?? 'none');
      setDurationMinutes(existingTask.durationMinutes ? String(existingTask.durationMinutes) : '');
      setBudgetStr(
        existingTask.budgetMinor > 0 ? String(existingTask.budgetMinor / 100).replace('.', ',') : ''
      );
      setTagsStr(existingTask.tags.join(', '));
      setDescription(existingTask.description ?? '');
      setAttachments(existingTask.attachments ?? []);
    } else {
      setTitle('');
      setKind(taskModal.initialKind ?? 'task');
      setDeadlineDate(taskModal.initialDate ?? '');
      setDeadlineTime('');
      setProjectId('');
      setPriority('medium');
      setRepeatType('none');
      setDurationMinutes('');
      setBudgetStr('');
      setTagsStr('');
      setDescription('');
      setAttachments([]);
    }
  }, [taskModal.open, existingTask, taskModal.initialKind, taskModal.initialDate]);

  const parsed = useMemo(
    () => (existingTask ? null : parseTaskPhrase(title)),
    [title, existingTask]
  );

  if (!taskModal.open) return null;

  const applyParsedDraft = () => {
    if (!parsed) return;
    setTitle(parsed.cleanTitle);
    if (parsed.deadlineDate) setDeadlineDate(parsed.deadlineDate);
    if (parsed.deadlineTime) setDeadlineTime(parsed.deadlineTime);
    if (parsed.priority) setPriority(parsed.priority);
    if (parsed.repeat) setRepeatType(parsed.repeat.type);
    if (parsed.durationMinutes) setDurationMinutes(String(parsed.durationMinutes));
    if (parsed.budgetMinor) setBudgetStr(String(parsed.budgetMinor / 100));
    if (parsed.tags.length > 0) setTagsStr(parsed.tags.join(', '));
  };

  const handleAttach = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (file.size > 2 * 1024 * 1024) {
      setError('Размер вложения не должен превышать 2 МБ');
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      setAttachments((prev) => [
        ...prev,
        {
          id: `att-${Date.now()}`,
          name: file.name,
          mimeType: file.type || 'application/octet-stream',
          sizeBytes: file.size,
          dataUrl: typeof reader.result === 'string' ? reader.result : undefined,
        },
      ]);
    };
    reader.readAsDataURL(file);
    e.target.value = '';
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleanTitle = title.trim();
    if (!cleanTitle) {
      setError('Укажите название задачи');
      return;
    }

    let budgetMinor = 0;
    if (budgetStr.trim()) {
      const parsedBudget = parseAmountInputToMinor(budgetStr);
      if (!parsedBudget) {
        setError('Проверьте сумму бюджета');
        return;
      }
      budgetMinor = parsedBudget;
    }

    const dur = durationMinutes.trim() ? Number.parseInt(durationMinutes, 10) : null;
    const tags = tagsStr
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);

    saveTask(
      {
        title: cleanTitle,
        description: description.trim() || undefined,
        status: existingTask?.status ?? 'todo',
        kind,
        priority,
        projectId: projectId || null,
        tags,
        deadlineDate: deadlineDate || null,
        deadlineTime: deadlineTime || null,
        allDay: !deadlineTime,
        repeat: repeatType === 'none' ? null : { type: repeatType, interval: 1 },
        durationMinutes: dur && dur > 0 ? dur : null,
        budgetMinor,
        financialAccountId: existingTask?.financialAccountId ?? null,
        financialPaid: existingTask?.financialPaid ?? false,
        attachments,
        pinned: existingTask?.pinned ?? false,
        spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
      },
      existingTask?.id
    );

    closeTaskModal();
  };

  return (
    <div
      className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
      onClick={closeTaskModal}
    >
      <section
        role="dialog"
        aria-modal="true"
        aria-label={existingTask ? 'Редактировать задачу' : 'Новая задача'}
        onClick={(e) => e.stopPropagation()}
        className="w-full md:max-w-lg bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl max-h-[92dvh] overflow-y-auto"
      >
        <div className="w-10 h-1 rounded-full bg-[var(--line)] mx-auto mb-3 md:hidden" />
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-xl font-bold tracking-tight">
            {existingTask
              ? 'Редактировать'
              : kind === 'event'
              ? 'Новое событие'
              : 'Новая задача'}
          </h2>
          <button
            onClick={closeTaskModal}
            aria-label="Закрыть"
            className="w-11 h-11 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="grid grid-cols-2 gap-1 p-1 bg-[var(--raised)] rounded-xl">
            <button
              type="button"
              onClick={() => setKind('task')}
              className={`h-9 rounded-lg text-sm font-semibold transition-colors ${
                kind === 'task'
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              Задача
            </button>
            <button
              type="button"
              onClick={() => setKind('event')}
              className={`h-9 rounded-lg text-sm font-semibold transition-colors ${
                kind === 'event'
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              Событие
            </button>
          </div>

          <div>
            <label htmlFor="task-title" className="block text-xs text-[var(--muted)] mb-1">
              Название *
            </label>
            <input
              id="task-title"
              autoFocus
              required
              maxLength={160}
              value={title}
              onChange={(e) => {
                setError(null);
                setTitle(e.target.value);
              }}
              placeholder="Например: Оплатить интернет завтра в 14:00 4990 ₽ #дом"
              className="w-full h-12 px-3.5 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-medium focus:outline-2 focus:outline-[var(--accent)]"
            />
          </div>

          {parsed && parsed.hasMatches && (
            <div className="p-3 rounded-xl bg-[var(--tint)] text-xs space-y-2">
              <div className="flex items-center justify-between gap-2">
                <span className="font-semibold text-[var(--accent)] flex items-center gap-1.5">
                  <Sparkles className="w-3.5 h-3.5" />
                  Распознано в тексте
                </span>
                <button
                  type="button"
                  onClick={applyParsedDraft}
                  className="px-2.5 py-1 rounded-lg bg-[var(--accent)] text-[var(--onaccent)] font-semibold whitespace-nowrap"
                >
                  Применить к полям
                </button>
              </div>
              <div className="text-[var(--ink)] flex flex-wrap gap-x-3 gap-y-1">
                {parsed.deadlineDate && <span>Дата: {parsed.deadlineDate}</span>}
                {parsed.deadlineTime && <span>Время: {parsed.deadlineTime}</span>}
                {parsed.priority && (
                  <span>Приоритет: {parsed.priority === 'urgent' ? 'Срочный' : 'Высокий'}</span>
                )}
                {parsed.repeat && <span>Повтор: {parsed.repeat.type}</span>}
                {parsed.durationMinutes && <span>Длительность: {parsed.durationMinutes} мин</span>}
                {parsed.budgetMinor && <span>Бюджет: {formatMoney(parsed.budgetMinor)}</span>}
                {parsed.tags.length > 0 && <span>Теги: {parsed.tags.join(', ')}</span>}
              </div>
            </div>
          )}

          {error && (
            <div className="text-sm text-[var(--red)] bg-[var(--red-tint)] px-3 py-2 rounded-xl">
              {error}
            </div>
          )}

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label htmlFor="task-date" className="block text-xs text-[var(--muted)] mb-1">
                Дата
              </label>
              <input
                id="task-date"
                type="date"
                value={deadlineDate}
                onChange={(e) => setDeadlineDate(e.target.value)}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
            </div>
            <div>
              <label htmlFor="task-time" className="block text-xs text-[var(--muted)] mb-1">
                Время
              </label>
              <input
                id="task-time"
                type="time"
                value={deadlineTime}
                onChange={(e) => setDeadlineTime(e.target.value)}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label htmlFor="task-project" className="block text-xs text-[var(--muted)] mb-1">
                Проект
              </label>
              <select
                id="task-project"
                value={projectId}
                onChange={(e) => setProjectId(e.target.value)}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              >
                <option value="">Входящие</option>
                {state.projects
                  .filter((p) => !p.archived)
                  .map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.name}
                    </option>
                  ))}
              </select>
            </div>
            <div>
              <label htmlFor="task-priority" className="block text-xs text-[var(--muted)] mb-1">
                Приоритет
              </label>
              <select
                id="task-priority"
                value={priority}
                onChange={(e) => setPriority(e.target.value as TaskPriority)}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              >
                <option value="low">Низкий</option>
                <option value="medium">Обычный</option>
                <option value="high">Высокий</option>
                <option value="urgent">Срочный</option>
              </select>
            </div>
          </div>

          <details className="rounded-xl border border-[var(--line)] bg-[var(--bg)] p-3">
            <summary className="text-sm font-semibold cursor-pointer select-none">
              Дополнительно: повтор, бюджет, теги и вложения
            </summary>
            <div className="pt-3 space-y-3">
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label htmlFor="task-repeat" className="block text-xs text-[var(--muted)] mb-1">
                    Повтор
                  </label>
                  <select
                    id="task-repeat"
                    value={repeatType}
                    onChange={(e) => setRepeatType(e.target.value as RepeatType)}
                    className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
                  >
                    <option value="none">Без повтора</option>
                    <option value="daily">Каждый день</option>
                    <option value="weekdays">По будням</option>
                    <option value="weekly">Еженедельно</option>
                    <option value="monthly">Ежемесячно</option>
                    <option value="yearly">Ежегодно</option>
                  </select>
                </div>
                <div>
                  <label htmlFor="task-duration" className="block text-xs text-[var(--muted)] mb-1">
                    Длительность (мин)
                  </label>
                  <input
                    id="task-duration"
                    type="number"
                    min={1}
                    max={480}
                    value={durationMinutes}
                    onChange={(e) => setDurationMinutes(e.target.value)}
                    placeholder="25"
                    className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label htmlFor="task-budget" className="block text-xs text-[var(--muted)] mb-1">
                    Финансовый бюджет, ₽
                  </label>
                  <input
                    id="task-budget"
                    type="text"
                    inputMode="decimal"
                    value={budgetStr}
                    onChange={(e) => setBudgetStr(e.target.value)}
                    placeholder="0"
                    className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
                  />
                </div>
                <div>
                  <label htmlFor="task-tags" className="block text-xs text-[var(--muted)] mb-1">
                    Теги через запятую
                  </label>
                  <input
                    id="task-tags"
                    type="text"
                    value={tagsStr}
                    onChange={(e) => setTagsStr(e.target.value)}
                    placeholder="дом, счета"
                    className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
                  />
                </div>
              </div>

              <div>
                <label htmlFor="task-desc" className="block text-xs text-[var(--muted)] mb-1">
                  Описание
                </label>
                <textarea
                  id="task-desc"
                  rows={3}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Заметки к задаче"
                  className="w-full p-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
                />
              </div>

              <div className="space-y-2">
                <button
                  type="button"
                  onClick={() => fileRef.current?.click()}
                  className="h-9 px-3 rounded-lg border border-[var(--line)] bg-[var(--surface)] text-xs font-semibold flex items-center gap-1.5"
                >
                  <Paperclip className="w-3.5 h-3.5" />
                  <span>Прикрепить файл (до 2 МБ)</span>
                </button>
                <input ref={fileRef} type="file" onChange={handleAttach} className="hidden" />
                {attachments.length > 0 && (
                  <div className="space-y-1">
                    {attachments.map((att) => (
                      <div
                        key={att.id}
                        className="flex items-center justify-between text-xs px-2.5 py-1.5 rounded-lg bg-[var(--surface)] border border-[var(--line)]"
                      >
                        <span className="truncate">{att.name}</span>
                        <button
                          type="button"
                          onClick={() =>
                            setAttachments((prev) => prev.filter((a) => a.id !== att.id))
                          }
                          className="text-[var(--red)] p-1"
                        >
                          <Trash2 className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </div>
          </details>

          <button
            type="submit"
            className="w-full h-12 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] font-semibold text-sm hover:opacity-95 transition-opacity"
          >
            {existingTask ? 'Сохранить изменения' : 'Создать'}
          </button>
        </form>
      </section>
    </div>
  );
};
