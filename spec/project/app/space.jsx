// space.jsx — Space lens: tasks grouped by project, with Inbox pinned

function sortTasks(list) {
  return [...list].sort((a, b) => {
    if (a.done !== b.done) return a.done ? 1 : -1;       // done to bottom
    const as = a.start || a.end, bs = b.start || b.end;
    if (!as && bs) return 1;
    if (as && !bs) return -1;
    if (!as && !bs) return 0;
    return window.diffDays(as, bs);                       // earliest start first
  });
}

function TaskCard({ task, onToggle, onOpen, index }) {
  const done = task.done;
  const T = window.T;
  return (
    <div onClick={() => onOpen(task)} style={{
      display: 'flex', alignItems: 'center', gap: 12,
      padding: '11px 13px', background: T.surface,
      borderRadius: T.rCard, border: '1px solid ' + T.line, cursor: 'pointer',
      boxShadow: done ? 'none' : T.shCard, opacity: done ? 0.62 : 1,
      transition: 'opacity .25s, box-shadow .2s, transform .12s',
    }}>
      <button onClick={(e) => { e.stopPropagation(); window.haptic(); onToggle(task.id); }}
        style={{
          width: 23, height: 23, borderRadius: 8, flexShrink: 0, padding: 0, cursor: 'pointer',
          border: done ? 'none' : '2px solid ' + (window.T.dark ? '#4A463E' : '#D6D3CA'),
          background: done ? window.SPACE.hex : window.T.surface,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: '#fff', transition: 'all .18s',
          animation: done ? 'checkPop .3s ease' : 'none',
        }}>
        {done && <window.IconCheck size={14} />}
      </button>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{
          fontSize: 14.5, fontWeight: 500, color: done ? '#A4A199' : T.ink,
          textDecoration: done ? 'line-through' : 'none',
          lineHeight: 1.35, wordBreak: 'break-word',
        }}>{task.name}</div>
        {task.detail && task.detail.trim() && (
          <div style={{ fontSize: 12, color: done ? '#B7B4AC' : T.ink2, marginTop: 2, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{task.detail}</div>
        )}
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 5, flexShrink: 0 }}>
        <window.StatusChip start={task.start} end={task.end} dim={done} />
        {task.note && task.note.trim() && (
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 3, fontSize: 10.5, fontWeight: 600, color: '#B0ADA3' }}>
            <window.IconNote size={12} /> หมายเหตุ
          </span>
        )}
      </div>
    </div>
  );
}

function GroupHeader({ icon, color, name, range, pinned, onEdit }) {
  const T = window.T;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 9, padding: '2px 4px 10px' }}>
      {icon ? <span style={{ color: window.INBOX_COLOR.hex, display: 'flex' }}>{icon}</span>
            : <window.Dot color={color} size={11} ring />}
      <span style={{ fontSize: 15, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap', flexShrink: 0, letterSpacing: -0.1 }}>{name}</span>
      {pinned && <window.IconPin size={13} style={{ color: '#C2BEB4' }} />}
      <span style={{ flex: 1 }} />
      {range && <span style={{ fontSize: 11.5, color: T.ink3, fontWeight: 600, whiteSpace: 'nowrap', flexShrink: 0 }}>{range}</span>}
      {onEdit && (
        <button onClick={(e) => { e.stopPropagation(); window.haptic(6); onEdit(); }} aria-label="แก้ไขโปรเจกต์" style={{
          width: 27, height: 27, borderRadius: 9, flexShrink: 0, cursor: 'pointer',
          border: 'none', background: 'transparent', color: '#BCB8AE',
          display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 0,
        }}><window.IconEdit size={15} /></button>
      )}
    </div>
  );
}

function ProjectTabs({ projects, filter, onFilter }) {
  const T = window.T;
  const tab = (active, key, content) => (
    <button key={key} onClick={() => { window.haptic(6); onFilter(key); }} style={{
      display: 'flex', alignItems: 'center', gap: 7, flexShrink: 0, cursor: 'pointer',
      padding: '7px 14px', borderRadius: 99, fontSize: 13, fontWeight: 600, whiteSpace: 'nowrap',
      border: '1px solid ' + (active ? 'transparent' : T.line),
      background: active ? window.SPACE.hex : T.surface,
      color: active ? '#fff' : '#73706A',
      boxShadow: active ? '0 2px 8px rgba(42,157,111,0.28)' : 'none',
      transition: 'background .2s, color .2s, box-shadow .2s',
    }}>{content}</button>
  );
  const dotTab = (p) => {
    const active = filter === p.id;
    return (
      <button key={p.id} onClick={() => { window.haptic(6); onFilter(p.id); }} style={{
        display: 'flex', alignItems: 'center', gap: 7, flexShrink: 0, cursor: 'pointer',
        padding: '7px 14px', borderRadius: 99, fontSize: 13, fontWeight: 600, whiteSpace: 'nowrap',
        border: '1px solid ' + (active ? window.colorOf(p.color).hex : T.line),
        background: active ? window.colorOf(p.color).soft : T.surface,
        color: active ? '#4a4843' : '#73706A',
        transition: 'background .2s, border-color .2s',
      }}>
        <window.Dot color={p.color} size={8} />{p.name}
      </button>
    );
  };
  const ref = React.useRef(null);
  window.useDragScroll(ref);
  return (
    <div ref={ref} style={{ display: 'flex', gap: 8, overflowX: 'auto', padding: '4px 16px 14px', scrollbarWidth: 'none', cursor: 'grab', userSelect: 'none', WebkitUserSelect: 'none' }}>
      {tab(filter === 'all', 'all', 'ทั้งหมด')}
      {projects.map(p => dotTab(p))}
    </div>
  );
}

function SpaceView({ projects, tasks, filter, onFilter, onToggleDone, onOpenTask, onEditProject, highlight }) {
  const T = window.T;
  const [openDone, setOpenDone] = React.useState({});
  const inboxTasks = sortTasks(tasks.filter(t => t.project === 'inbox'));

  const groups = [];
  if (filter === 'all' || filter === 'inbox') {
    if (inboxTasks.length) groups.push({ key: 'inbox', inbox: true, name: 'กล่องเข้า', tasks: inboxTasks });
  }
  projects.forEach(p => {
    if (filter !== 'all' && filter !== p.id) return;
    const list = sortTasks(tasks.filter(t => t.project === p.id));
    if (list.length || filter === p.id) groups.push({ key: p.id, project: p, name: p.name, color: p.color, range: window.fmtRange(p.start, p.end), tasks: list });
  });

  let rowI = 0;
  return (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
      <ProjectTabs projects={projects} filter={filter} onFilter={onFilter} />
      <window.RevealView key={filter} style={{ flex: 1, minHeight: 0, overflowY: 'auto', padding: '0 16px 132px' }}>
        {groups.map(g => (
          <div key={g.key} style={{
            marginBottom: 20,
            ...(highlight === g.key ? { animation: 'flashHi 1.4s ease' } : {}),
          }}>
            <GroupHeader icon={g.inbox ? <window.IconInbox size={16} /> : null} color={g.color}
              name={g.name} range={g.range} pinned={g.inbox}
              onEdit={g.inbox ? null : () => onEditProject(g.project)} />
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              {g.tasks.length === 0 && (
                <div style={{ fontSize: 13, color: T.ink3, padding: '10px 14px', background: T.surface, borderRadius: T.rCard, border: '1px dashed ' + T.line }}>ยังไม่มีงานในโปรเจกต์นี้ — กดปุ่ม + เพื่อเพิ่ม</div>
              )}
              {g.tasks.filter(t => !t.done).map(t => (
                <TaskCard key={t.id} task={t} onToggle={onToggleDone} onOpen={onOpenTask} />
              ))}
              {(() => {
                const done = g.tasks.filter(t => t.done);
                if (!done.length) return null;
                const isOpen = !!openDone[g.key];
                return (
                  <React.Fragment>
                    <button onClick={() => { window.haptic(6); setOpenDone(s => ({ ...s, [g.key]: !s[g.key] })); }} style={{
                      display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', width: '100%',
                      padding: '9px 13px', borderRadius: 11, border: 'none', background: T.inset,
                      fontFamily: 'inherit', fontSize: 12.5, fontWeight: 700, color: T.ink2, whiteSpace: 'nowrap',
                      marginTop: done.length && g.tasks.some(t => !t.done) ? 2 : 0,
                    }}>
                      <window.IconCheck size={13} style={{ color: window.SPACE.hex }} />
                      เสร็จแล้ว {done.length} รายการ
                      <span style={{ flex: 1 }} />
                      <window.IconChevR size={15} style={{ transform: isOpen ? 'rotate(90deg)' : 'none', transition: 'transform .2s', color: T.ink3 }} />
                    </button>
                    {isOpen && done.map(t => (
                      <TaskCard key={t.id} task={t} onToggle={onToggleDone} onOpen={onOpenTask} />
                    ))}
                  </React.Fragment>
                );
              })()}
            </div>
          </div>
        ))}
        {groups.length === 0 && (
          <div style={{ textAlign: 'center', marginTop: 80, padding: '0 30px' }}>
            <div style={{ width: 64, height: 64, borderRadius: 20, background: window.SPACE.soft, display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 16px', color: window.SPACE.hex }}>
              <window.IconInbox size={30} />
            </div>
            <div style={{ fontSize: 15.5, fontWeight: 700, color: T.ink, marginBottom: 4 }}>ยังไม่มีงาน</div>
            <div style={{ fontSize: 13, color: T.ink2, lineHeight: 1.5 }}>แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานแรกของคุณ</div>
          </div>
        )}
      </window.RevealView>
    </div>
  );
}

Object.assign(window, { SpaceView, sortTasks });
