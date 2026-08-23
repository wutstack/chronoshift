// time.jsx — Time lens: Gantt timeline + Day (hourly agenda)

const DAY_W = 36, LEFT_W = 142, ROW_H = 32, HEAD_H = 44;

function ganttWindow(projects, tasks) {
  const dates = [];
  projects.forEach(p => { if (p.start) dates.push(p.start); if (p.end) dates.push(p.end); });
  tasks.forEach(t => { if (t.start) dates.push(t.start); if (t.end) dates.push(t.end); });
  let min = window.offsetISO(-3), max = window.offsetISO(14);
  dates.forEach(d => { if (window.diffDays(d, min) < 0) min = d; if (window.diffDays(d, max) > 0) max = d; });
  min = window.addDays(min, -1); max = window.addDays(max, 1);
  const n = window.diffDays(max, min) + 1;
  return { start: min, days: Array.from({ length: n }, (_, i) => window.addDays(min, i)) };
}

function Bar({ start, end, winStart, color, label, faint }) {
  if (!start && !end) return null;
  const s = start || end, e = end || start;
  const left = Math.max(0, window.diffDays(s, winStart)) * DAY_W;
  const right = (window.diffDays(e, winStart) + 1) * DAY_W;
  const c = window.colorOf(color);
  return (
    <div style={{
      position: 'absolute', left: left + 3, width: Math.max(DAY_W - 6, right - left - 6), top: 6, height: ROW_H - 12,
      background: faint ? c.soft : c.hex, borderRadius: 8,
      display: 'flex', alignItems: 'center', paddingLeft: 8,
      fontSize: 10.5, fontWeight: 700, color: faint ? c.hex : '#fff',
      whiteSpace: 'nowrap', overflow: 'hidden',
      boxShadow: faint ? 'none' : '0 1px 3px ' + c.hex + '44',
    }}>{label}</div>
  );
}

function GanttView({ projects, tasks, onJumpToProject }) {
  const T = window.T;
  const { start: winStart, days } = ganttWindow(projects, tasks);
  const todayIdx = window.diffDays(window.TODAY, winStart);
  const trackW = days.length * DAY_W;

  const groups = [];
  projects.forEach(p => groups.push({ project: p, tasks: tasks.filter(t => t.project === p.id && (t.start || t.end)) }));
  const inboxDated = tasks.filter(t => t.project === 'inbox' && (t.start || t.end));
  if (inboxDated.length) groups.push({ inbox: true, name: 'กล่องเข้า', tasks: inboxDated });

  const labelCell = (content, onClick, bold) => (
    <div onClick={onClick} style={{
      position: 'sticky', left: 0, zIndex: 5, width: LEFT_W, flexShrink: 0,
      height: ROW_H, display: 'flex', alignItems: 'center', gap: 7,
      padding: '0 8px 0 14px', background: bold ? T.inset : T.surface, borderRight: '1px solid ' + T.line,
      fontSize: bold ? 12.5 : 12, fontWeight: bold ? 700 : 500,
      color: bold ? T.ink : T.ink2, cursor: onClick ? 'pointer' : 'default',
      whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis',
    }}>{content}</div>
  );

  const scrollRef = React.useRef(null);
  React.useEffect(() => {
    const el = scrollRef.current;
    if (el && todayIdx >= 0) el.scrollLeft = Math.max(0, LEFT_W + todayIdx * DAY_W - 120);
  }, []);

  // Drag-to-pan (works with mouse + touch); suppresses click if dragged
  React.useEffect(() => {
    const el = scrollRef.current; if (!el) return;
    let down = false, sx = 0, sy = 0, sl = 0, st = 0, moved = false;
    const onDown = (e) => { down = true; moved = false; sx = e.clientX; sy = e.clientY; sl = el.scrollLeft; st = el.scrollTop; };
    const onMove = (e) => {
      if (!down) return;
      const dx = e.clientX - sx, dy = e.clientY - sy;
      if (Math.abs(dx) > 4 || Math.abs(dy) > 4) { moved = true; el.style.cursor = 'grabbing'; }
      el.scrollLeft = sl - dx; el.scrollTop = st - dy;
    };
    const onUp = () => { down = false; el.style.cursor = 'grab'; };
    const onClickCapture = (e) => { if (moved) { e.stopPropagation(); e.preventDefault(); moved = false; } };
    el.addEventListener('pointerdown', onDown);
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
    el.addEventListener('click', onClickCapture, true);
    return () => {
      el.removeEventListener('pointerdown', onDown);
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
      el.removeEventListener('click', onClickCapture, true);
    };
  }, []);

  return (
    <div ref={scrollRef} style={{ flex: 1, minHeight: 0, overflow: 'auto', padding: '0 0 132px', cursor: 'grab', userSelect: 'none', WebkitUserSelect: 'none', touchAction: 'pan-x pan-y' }}>
      <window.RevealView style={{ position: 'relative', width: LEFT_W + trackW, minWidth: '100%' }}>
        {/* today line */}
        {todayIdx >= 0 && todayIdx < days.length && (
          <div style={{ position: 'absolute', top: HEAD_H, bottom: 0, left: LEFT_W + todayIdx * DAY_W + DAY_W / 2, width: 2, background: window.TIME.hex, zIndex: 1, opacity: 0.85 }} />
        )}
        {/* header */}
        <div style={{ display: 'flex', position: 'sticky', top: 0, zIndex: 6, background: T.surface, borderBottom: '1px solid ' + T.line }}>
          <div style={{
            position: 'sticky', left: 0, zIndex: 7, width: LEFT_W, flexShrink: 0, height: HEAD_H,
            display: 'flex', alignItems: 'center', padding: '0 8px 0 14px',
            background: T.surface, borderRight: '1px solid ' + T.line,
            fontSize: 12, fontWeight: 700, color: T.ink2, whiteSpace: 'nowrap',
          }}>โปรเจกต์ / งาน</div>
          <div style={{ display: 'flex', width: trackW }}>
            {days.map((d, i) => {
              const dt = window.parseISO(d); const wknd = dt.getDay() === 0 || dt.getDay() === 6;
              const isToday = d === window.TODAY; const first = dt.getDate() === 1 || i === 0;
              return (
                <div key={d} style={{ width: DAY_W, flexShrink: 0, height: HEAD_H, position: 'relative', background: wknd ? T.inset : T.surface, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
                  {first && <div style={{ position: 'absolute', top: 4, left: 0, width: 60, fontSize: 9, fontWeight: 700, color: T.ink3, textAlign: 'left', paddingLeft: 4 }}>{window.TH_MONTH[dt.getMonth()]}</div>}
                  {isToday
                    ? <div style={{ width: 23, height: 23, borderRadius: 99, background: window.TIME.hex, color: '#fff', fontSize: 12, fontWeight: 700, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>{dt.getDate()}</div>
                    : <div style={{ fontSize: 12, fontWeight: 500, color: wknd ? T.ink3 : T.ink2 }}>{dt.getDate()}</div>}
                </div>
              );
            })}
          </div>
        </div>
        {/* rows */}
        {groups.map((g, gi) => (
          <div key={gi} style={{ borderBottom: '1px solid ' + T.lineSoft }}>
            {/* project row */}
            <div style={{ display: 'flex', background: T.inset }}>
              {labelCell(
                <React.Fragment>
                  {g.inbox ? <window.IconInbox size={14} style={{ color: window.INBOX_COLOR.hex }} /> : <window.Dot color={g.project.color} size={9} />}
                  <span style={{ flex: 1, minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{g.inbox ? g.name : g.project.name}</span>
                </React.Fragment>,
                g.inbox ? null : () => onJumpToProject(g.project.id), true)}
              <div style={{ position: 'relative', width: trackW, height: ROW_H }}>
                {g.project && <Bar start={g.project.start} end={g.project.end} winStart={winStart} color={g.project.color} faint />}
              </div>
            </div>
            {/* task rows */}
            {g.tasks.map(t => (
              <div key={t.id} style={{ display: 'flex' }}>
                {labelCell(<span style={{ flex: 1, minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap', paddingLeft: 16, opacity: t.done ? 0.5 : 1, textDecoration: t.done ? 'line-through' : 'none' }}>{t.name}</span>)}
                <div style={{ position: 'relative', width: trackW, height: ROW_H }}>
                  <Bar start={t.start} end={t.end} winStart={winStart} color={g.inbox ? 'inbox' : g.project.color} label={window.fmtRange(t.start, t.end)} />
                </div>
              </div>
            ))}
          </div>
        ))}
      </window.RevealView>
    </div>
  );
}

// ── Day agenda ─────────────────────────────────────────────────
function DayView({ projects, tasks, events, date, onDate, onJumpToProject, onOpenEvent }) {
  const T = window.T;
  const dt = window.parseISO(date);
  const isToday = date === window.TODAY;
  const projName = (id) => projects.find(p => p.id === id)?.name || 'กล่องเข้า';

  const dayTasks = tasks.filter(t => {
    if (t.done) return false;
    const s = t.start || t.end, e = t.end || t.start;
    if (!s) return false;
    return window.diffDays(date, s) >= 0 && window.diffDays(date, e) <= 0;
  });

  const dayEvents = window.withConflicts(events)
    .filter(e => e.date === date)
    .sort((a, b) => window.toMin(a.start) - window.toMin(b.start));

  const navBtn = { width: 38, height: 38, borderRadius: T.rBtn, border: '1px solid ' + T.line, background: T.surface, color: T.ink2, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', flexShrink: 0, boxShadow: T.shCard };
  const subhead = { fontSize: 11.5, fontWeight: 700, color: T.ink2, letterSpacing: 0.4, padding: '0 4px 11px', textTransform: 'uppercase' };

  return (
    <window.RevealView key={date} style={{ flex: 1, minHeight: 0, overflowY: 'auto', padding: '0 16px 132px' }}>
      {/* date navigator */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '0 0 16px' }}>
        <button onClick={() => { window.haptic(6); onDate(window.addDays(date, -1)); }} style={navBtn}><window.IconChevL size={18} /></button>
        <div style={{ flex: 1, textAlign: 'center' }}>
          <div style={{ fontSize: 16.5, fontWeight: 700, color: T.ink }}>
            {isToday ? 'วันนี้' : `วัน${['อาทิตย์','จันทร์','อังคาร','พุธ','พฤหัสบดี','ศุกร์','เสาร์'][dt.getDay()]}`}
          </div>
          <div style={{ fontSize: 12.5, color: T.ink2, fontWeight: 500, marginTop: 1 }}>{dt.getDate()} {window.TH_MONTH[dt.getMonth()]} {dt.getFullYear() + 543}</div>
        </div>
        <button onClick={() => { window.haptic(6); onDate(window.addDays(date, 1)); }} style={navBtn}><window.IconChevR size={18} /></button>
      </div>
      {!isToday && (
        <button onClick={() => onDate(window.TODAY)} style={{
          margin: '0 auto 16px', display: 'block', cursor: 'pointer',
          fontSize: 12, fontWeight: 700, color: window.TIME.deep, background: window.TIME.soft,
          border: 'none', borderRadius: 99, padding: '6px 15px',
        }}>กลับมาวันนี้</button>
      )}

      {/* working window tasks */}
      {dayTasks.length > 0 && (
        <div style={{ marginBottom: 22 }}>
          <div style={subhead}>กำลังทำในวันนี้</div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            {dayTasks.map(t => {
              const due = (t.end || t.start) === date;
              const c = window.colorOf(t.project === 'inbox' ? 'inbox' : projects.find(p => p.id === t.project)?.color);
              return (
                <div key={t.id} onClick={() => onJumpToProject(t.project)} style={{
                  display: 'flex', alignItems: 'center', gap: 11, padding: '11px 13px 11px 11px', cursor: 'pointer',
                  background: T.surface, border: '1px solid ' + T.line, borderRadius: T.rCard,
                  borderLeft: `3px solid ${c.hex}`, boxShadow: T.shCard,
                }}>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ fontSize: 14.5, fontWeight: 600, color: T.ink }}>{t.name}</div>
                    <div style={{ fontSize: 11.5, color: T.ink2, marginTop: 2 }}>{projName(t.project)}</div>
                  </div>
                  <span style={{ fontSize: 11, fontWeight: 700, color: due ? window.STATUS.future.fg : c.hex, background: due ? window.STATUS.future.bg : c.soft, padding: '5px 10px', borderRadius: 8, whiteSpace: 'nowrap' }}>
                    {due ? 'ครบกำหนด' : 'ช่วงทำงาน'}
                  </span>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* appointments */}
      <div style={subhead}>นัดหมาย</div>
      {dayEvents.length === 0 && (
        <div style={{ fontSize: 13, color: T.ink3, padding: '12px 14px', background: T.surface, borderRadius: T.rCard, border: '1px dashed ' + T.line }}>ไม่มีนัดหมายในวันนี้</div>
      )}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
        {dayEvents.map(ev => <EventItem key={ev.id} ev={ev} projName={projName} onOpen={onOpenEvent} />)}
      </div>
    </window.RevealView>
  );
}

function EventItem({ ev, projName, onOpen }) {
  const T = window.T;
  const c = window.colorOf(ev.project === 'inbox' ? 'inbox' : window.__projColor(ev.project));
  const conflict = !!ev.conflictWith;
  return (
    <div>
      {ev.type === 'onsite' && (
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '7px 12px', marginBottom: 7, background: T.inset, borderRadius: 11, color: T.ink2, fontSize: 12, fontWeight: 600 }}>
          <window.IconWalk size={15} />
          <span>เวลาเดินทาง {ev.travel || 30} นาที</span>
          <span style={{ flex: 1 }} />
          <span>{window.fromMin(window.toMin(ev.start) - (ev.travel || 30))}–{ev.start}</span>
        </div>
      )}
      <div onClick={() => onOpen(ev)} style={{
        display: 'flex', gap: 12, padding: '13px 14px 13px 13px', cursor: 'pointer',
        background: T.surface, border: '1px solid ' + (conflict ? '#EFC9C2' : T.line),
        borderRadius: T.rCard, borderLeft: `3px solid ${c.hex}`, boxShadow: T.shCard,
      }}>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
            <span style={{ fontSize: 15, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap' }}>{ev.title}</span>
            {ev.type === 'online' ? <window.IconVideo size={14} style={{ color: T.ink3 }} /> : <window.IconPin size={13} style={{ color: T.ink3 }} />}
          </div>
          <div style={{ fontSize: 11.5, color: T.ink2, marginTop: 3, display: 'flex', alignItems: 'center', gap: 5 }}>
            <window.Dot color={window.__projColor(ev.project)} size={6} />{projName(ev.project)}
          </div>
          {/* time chip */}
          <div style={{ marginTop: 9, display: 'flex', alignItems: 'center', gap: 7, flexWrap: 'wrap' }}>
            <span style={{
              display: 'inline-flex', alignItems: 'center', gap: 5, fontSize: 12, fontWeight: 700,
              padding: '5px 10px', borderRadius: 8,
              color: conflict ? '#fff' : T.ink2, background: conflict ? window.STATUS.overdue.fg : T.sunk,
            }}>
              {conflict ? <window.IconWarn size={12} /> : <window.IconClock size={12} />}
              {ev.start}–{ev.end}
            </span>
            {ev.type === 'online' && ev.link && (
              <button onClick={(e) => { e.stopPropagation(); window.open(ev.link, '_blank'); }} style={{
                display: 'inline-flex', alignItems: 'center', gap: 5, cursor: 'pointer',
                fontSize: 12, fontWeight: 700, color: '#fff', background: window.TIME.hex,
                border: 'none', borderRadius: 8, padding: '6px 12px', boxShadow: '0 2px 7px ' + window.TIME.hex + '44', whiteSpace: 'nowrap',
              }}><window.IconVideo size={13} />เข้าประชุม</button>
            )}
          </div>
          {conflict && (
            <div style={{ marginTop: 8, fontSize: 11.5, color: window.STATUS.overdue.fg, fontWeight: 700, display: 'flex', alignItems: 'center', gap: 5 }}>
              <window.IconWarn size={12} />ชนกับ "{ev.conflictWith}"
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

function TimeView({ projects, tasks, events, sub, dayDate, onDate, onJumpToProject, onOpenEvent }) {
  // expose project-color lookup for EventItem
  window.__projColor = (id) => projects.find(p => p.id === id)?.color || 'inbox';
  return sub === 'gantt'
    ? <GanttView projects={projects} tasks={tasks} onJumpToProject={onJumpToProject} />
    : <DayView projects={projects} tasks={tasks} events={events} date={dayDate} onDate={onDate} onJumpToProject={onJumpToProject} onOpenEvent={onOpenEvent} />;
}

Object.assign(window, { TimeView });
