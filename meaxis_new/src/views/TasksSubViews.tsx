import React, { useState } from 'react';
import { Check, Circle, CopyCheck, Folder, GitMerge, Pin, Plus, RotateCcw, Trash2 } from 'lucide-react';
import { useMeAxis } from '../state/MeAxisContext';

export const ProjectsView: React.FC = () => {
  const { state, addProject, toggleProjectPin, mergeProjects, navigate } = useMeAxis();
  const [name, setName] = useState('');
  const [color, setColor] = useState('#5545CF');

  const activeProjects = state.projects
    .filter((p) => !p.archived)
    .slice()
    .sort((a, b) => Number(b.pinned) - Number(a.pinned));

  const [mergeSource, setMergeSource] = useState(activeProjects[0]?.id ?? '');
  const [mergeTarget, setMergeTarget] = useState(activeProjects[1]?.id ?? '');
  const [confirmMerge, setConfirmMerge] = useState(false);

  const allTags = Array.from(
    new Set(state.tasks.flatMap((t) => t.tags).filter(Boolean))
  );

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Новый проект</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!name.trim()) return;
            addProject(name, color);
            setName('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Название проекта"
            className="flex-1 min-w-[180px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="color"
            value={color}
            onChange={(e) => setColor(e.target.value)}
            aria-label="Цвет проекта"
            className="w-11 h-11 p-1 rounded-xl border border-[var(--line)] bg-[var(--bg)] cursor-pointer"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold flex items-center gap-1.5"
          >
            <Plus className="w-4 h-4" />
            <span>Добавить</span>
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {activeProjects.map((proj) => {
          const count = state.tasks.filter(
            (t) => t.projectId === proj.id && !t.archived && !t.deletedAt && t.status !== 'done'
          ).length;
          return (
            <div
              key={proj.id}
              className="px-4 py-3.5 flex items-center justify-between gap-3 hover:bg-[var(--raised)]"
            >
              <button
                onClick={() => navigate('tasks', { projectFilter: proj.id })}
                className="flex items-center gap-3 min-w-0 flex-1 text-left"
              >
                <span
                  className="w-9 h-9 rounded-xl flex items-center justify-center text-white shrink-0"
                  style={{ backgroundColor: proj.color }}
                >
                  <Folder className="w-4 h-4" />
                </span>
                <div className="min-w-0">
                  <div className="font-semibold text-sm truncate">{proj.name}</div>
                  <div className="text-xs text-[var(--muted)] tabular-nums">
                    Активных задач: {count}
                  </div>
                </div>
              </button>
              <button
                onClick={() => toggleProjectPin(proj.id)}
                aria-label={proj.pinned ? 'Открепить проект' : 'Закрепить проект'}
                className={`w-9 h-9 rounded-lg flex items-center justify-center border shrink-0 ${
                  proj.pinned
                    ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                    : 'border-[var(--line)] text-[var(--muted)]'
                }`}
              >
                <Pin className="w-4 h-4" />
              </button>
            </div>
          );
        })}
      </div>

      {activeProjects.length >= 2 && (
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
          <h2 className="text-base font-bold flex items-center gap-2">
            <GitMerge className="w-4 h-4 text-[var(--accent)]" />
            Объединить проекты
          </h2>
          <p className="text-xs text-[var(--muted)]">
            Все задачи и цели из первого проекта будут перенесены во второй, исходный проект удалится.
          </p>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
            <select
              value={mergeSource}
              onChange={(e) => {
                setMergeSource(e.target.value);
                setConfirmMerge(false);
              }}
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs"
            >
              {activeProjects.map((p) => (
                <option key={p.id} value={p.id}>
                  Перенести из: {p.name}
                </option>
              ))}
            </select>
            <select
              value={mergeTarget}
              onChange={(e) => {
                setMergeTarget(e.target.value);
                setConfirmMerge(false);
              }}
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs"
            >
              {activeProjects.map((p) => (
                <option key={p.id} value={p.id}>
                  В проект: {p.name}
                </option>
              ))}
            </select>
          </div>
          {confirmMerge ? (
            <div className="flex items-center gap-2">
              <button
                onClick={() => {
                  mergeProjects(mergeSource, mergeTarget);
                  setConfirmMerge(false);
                }}
                disabled={!mergeSource || !mergeTarget || mergeSource === mergeTarget}
                className="h-10 px-4 rounded-xl bg-[var(--red)] text-white text-xs font-semibold disabled:opacity-40"
              >
                Подтвердить слияние
              </button>
              <button
                onClick={() => setConfirmMerge(false)}
                className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs"
              >
                Отмена
              </button>
            </div>
          ) : (
            <button
              onClick={() => setConfirmMerge(true)}
              disabled={!mergeSource || !mergeTarget || mergeSource === mergeTarget}
              className="h-10 px-4 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold disabled:opacity-40"
            >
              Объединить
            </button>
          )}
        </div>
      )}

      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-2">Теги задач</h2>
        {allTags.length === 0 ? (
          <p className="text-sm text-[var(--muted)]">Тегов пока нет</p>
        ) : (
          <div className="text-sm text-[var(--muted)] leading-relaxed">
            {allTags.map((tag, i) => (
              <React.Fragment key={tag}>
                <span className="text-[var(--ink)] font-medium">#{tag}</span>
                {i < allTags.length - 1 ? <span className="mx-2">·</span> : null}
              </React.Fragment>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export const TemplatesView: React.FC = () => {
  const { state, applyTemplate, addTemplate, navigate } = useMeAxis();
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [itemsText, setItemsText] = useState('');

  const handleAdd = (e: React.FormEvent) => {
    e.preventDefault();
    const lines = itemsText
      .split('\n')
      .map((l) => l.trim())
      .filter(Boolean);
    if (!name.trim() || lines.length === 0) return;
    addTemplate({
      name: name.trim(),
      description: description.trim() || `Пакет из ${lines.length} задач`,
      items: lines.map((title) => ({
        title,
        priority: 'medium',
        durationMinutes: 20,
      })),
    });
    setName('');
    setDescription('');
    setItemsText('');
  };

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold">Готовые шаблоны</h2>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          {state.templates.map((tpl) => (
            <div
              key={tpl.id}
              className="p-4 rounded-xl bg-[var(--bg)] border border-[var(--line)] flex flex-col justify-between gap-3"
            >
              <div>
                <div className="flex items-center gap-2">
                  <CopyCheck className="w-4 h-4 text-[var(--accent)]" />
                  <h3 className="text-sm font-bold">{tpl.name}</h3>
                </div>
                <p className="text-xs text-[var(--muted)] mt-1">{tpl.description}</p>
                <ul className="mt-2.5 space-y-1 text-xs text-[var(--ink)]">
                  {tpl.items.map((item, idx) => (
                    <li key={idx} className="truncate">
                      • {item.title}
                    </li>
                  ))}
                </ul>
              </div>
              <button
                onClick={() => {
                  applyTemplate(tpl.id);
                  navigate('tasks');
                }}
                className="h-10 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
              >
                Создать задачи по шаблону ({tpl.items.length})
              </button>
            </div>
          ))}
        </div>
      </div>

      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold">Новый шаблон</h2>
        <form onSubmit={handleAdd} className="space-y-2.5">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Название шаблона"
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <input
              type="text"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Краткое описание"
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
          </div>
          <textarea
            rows={3}
            value={itemsText}
            onChange={(e) => setItemsText(e.target.value)}
            placeholder="Список задач (по одной на строке)…"
            className="w-full p-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-10 px-4 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
          >
            Сохранить шаблон
          </button>
        </form>
      </div>
    </div>
  );
};

export const ShoppingListView: React.FC = () => {
  const { state, toggleShoppingItem, addShoppingItem, clearCompletedShopping } = useMeAxis();
  const [title, setTitle] = useState('');
  const [qty, setQty] = useState('');

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!title.trim()) return;
            addShoppingItem(title, qty);
            setTitle('');
            setQty('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="Добавить позицию в список покупок…"
            className="flex-1 min-w-[180px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            value={qty}
            onChange={(e) => setQty(e.target.value)}
            placeholder="Кол-во"
            className="w-24 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {state.shoppingItems.length === 0 ? (
          <div className="py-10 text-center text-sm text-[var(--muted)]">Список пуст</div>
        ) : (
          state.shoppingItems.map((item) => (
            <button
              key={item.id}
              onClick={() => toggleShoppingItem(item.id)}
              className="w-full px-4 py-3 flex items-center justify-between gap-3 text-left hover:bg-[var(--raised)]"
            >
              <span className="flex items-center gap-3 min-w-0">
                <span className="text-[var(--accent)] shrink-0">
                  {item.done ? <Check className="w-5 h-5" /> : <Circle className="w-5 h-5" />}
                </span>
                <span
                  className={`text-sm font-medium truncate ${
                    item.done ? 'line-through text-[var(--muted)]' : ''
                  }`}
                >
                  {item.title}
                </span>
              </span>
              {item.quantity && (
                <span className="text-xs text-[var(--muted)] shrink-0">{item.quantity}</span>
              )}
            </button>
          ))
        )}
      </div>

      {state.shoppingItems.some((i) => i.done) && (
        <button
          onClick={clearCompletedShopping}
          className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs font-semibold hover:bg-[var(--raised)]"
        >
          Убрать купленные позиции
        </button>
      )}
    </div>
  );
};

export const TrashView: React.FC = () => {
  const { state, restoreTask, purgeTask } = useMeAxis();
  const [confirmPurgeId, setConfirmPurgeId] = useState<string | null>(null);

  const items = state.tasks.filter((t) => t.archived || t.deletedAt);

  return (
    <div className="space-y-4">
      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {items.length === 0 ? (
          <div className="py-12 text-center text-sm text-[var(--muted)]">
            Архив и корзина пусты
          </div>
        ) : (
          items.map((t) => (
            <div key={t.id} className="px-4 py-3 flex items-center justify-between gap-3">
              <div className="min-w-0 flex-1">
                <div className="text-sm font-semibold truncate">{t.title}</div>
                <div className="text-xs text-[var(--muted)]">
                  {t.deletedAt ? `Удалено ${t.deletedAt}` : 'В архиве'}
                </div>
              </div>
              <div className="flex items-center gap-2 shrink-0">
                <button
                  onClick={() => restoreTask(t.id)}
                  className="h-9 px-3 rounded-lg bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold flex items-center gap-1"
                >
                  <RotateCcw className="w-3.5 h-3.5" />
                  <span>Вернуть</span>
                </button>
                {confirmPurgeId === t.id ? (
                  <button
                    onClick={() => {
                      purgeTask(t.id);
                      setConfirmPurgeId(null);
                    }}
                    className="h-9 px-3 rounded-lg bg-[var(--red)] text-white text-xs font-semibold"
                  >
                    Удалить навсегда
                  </button>
                ) : (
                  <button
                    onClick={() => setConfirmPurgeId(t.id)}
                    aria-label="Удалить навсегда"
                    className="w-9 h-9 rounded-lg hover:bg-[var(--red-tint)] text-[var(--red)] flex items-center justify-center"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                )}
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
