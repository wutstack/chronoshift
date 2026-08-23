// views.jsx — Space master-detail + wide Time Gantt (desktop/tablet content)

const SELECTED_ID = 't4';

function DListCard({ task, selected }) {
  const T = window.T;
  const done = task.done;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 11, padding: '11px 12px', borderRadius: 12,
      background: selected ? window.SPACE.soft : T.surface,
      border: '1px solid ' + (selected ? window.SPACE.hex : T.line),
      boxShadow: selected ? 'none' : T.shCard, opacity: done ? 0.6 : 1 }}>
      <div style={{ width: 21, height: 21, borderRadius: 7, flexShrink: 0, border: done ? 'none' : '2px solid #D6D3CA',
        background: done ? window.SPACE.hex : T.surface, display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#fff' }}>
        {done && <window.IconCheck size={13} />}
      </div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 14, fontWeight: 600, color: done ? T.ink3 : T.ink, textDecoration: done ? 'line-through' : 'none', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{task.name}</div>
        {task.detail && task.detail.trim() && <div style={{ fontSize: 11.5, color: T.ink2, marginTop: 2, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{task.detail}</div>}
      </div>
      <window.StatusChip start={task.start} end={task.end} dim={done} />
    </div>
  );
}

function DGroup({ icon, color, name, range, tasks }) {
  const T = window.T;
  return (
    <div style={{ marginBottom: 18 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 9, padding: '0 2px 9px' }}>
        {icon || <window.Dot color={color} size={10} ring />}
        <span style={{ fontSize: 14, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap' }}>{name}</span>
        <span style={{ flex: 1 }} />
        {range && <span style={{ fontSize: 11.5, color: T.ink3, fontWeight: 600 }}>{range}</span>}
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 7 }}>
        {tasks.map(t => <DListCard key={t.id} task={t} selected={t.id === SELECTED_ID} />)}
      </div>
    </div>
  );
}

function SpaceContent({ listWidth = 380 }) {
  const T = window.T;
  const tasksOf = (pid) => window.SEED_TASKS.filter(t => t.project === pid && !t.done);
  const sel = window.SEED_TASKS.find(t => t.id === SELECTED_ID);
  const selProj = window.SEED_PROJECTS.find(p => p.id === sel.project);

  return (
    <React.Fragment>
      {/* list column */}
      <div style={{ width: listWidth, flexShrink: 0, borderRight: '1px solid ' + T.line, display: 'flex', flexDirection: 'column', minHeight: 0 }}>
        <div style={{ display: 'flex', alignItems: 'center', padding: '18px 18px 14px' }}>
          <div>
            <div style={{ fontSize: 21, fontWeight: 700, color: T.ink, letterSpacing: -0.3, whiteSpace: 'nowrap' }}>งานของฉัน</div>
            <div style={{ fontSize: 12, color: T.ink2, marginTop: 1, whiteSpace: 'nowrap' }}>จัดกลุ่มตามโปรเจกต์</div>
          </div>
          <div style={{ flex: 1 }} />
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '8px 13px', borderRadius: 10, background: window.SPACE.hex, color: '#fff', fontSize: 13, fontWeight: 700, boxShadow: '0 2px 8px rgba(42,157,111,0.3)', whiteSpace: 'nowrap', flexShrink: 0 }}>
            <window.IconPlus size={15} />เพิ่มงาน
          </div>
        </div>
        <div style={{ flex: 1, overflow: 'hidden', padding: '0 16px 16px' }}>
          <DGroup icon={<window.IconInbox size={16} />} name="กล่องเข้า" tasks={tasksOf('inbox')} />
          {window.SEED_PROJECTS.slice(0, 2).map(p => (
            <DGroup key={p.id} color={p.color} name={p.name} range={window.fmtRange(p.start, p.end)} tasks={tasksOf(p.id)} />
          ))}
        </div>
      </div>
      {/* detail pane */}
      <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', background: T.bg }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '16px 22px', borderBottom: '1px solid ' + T.lineSoft }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 7, fontSize: 12.5, fontWeight: 700, color: window.colorOf(selProj.color).hex, background: window.colorOf(selProj.color).soft, padding: '5px 11px', borderRadius: 99, whiteSpace: 'nowrap' }}>
            <window.Dot color={selProj.color} size={8} />{selProj.name}
          </span>
          <span style={{ flex: 1 }} />
          {[<window.IconEdit size={17} />, <window.IconTrash size={17} />].map((ic, i) => (
            <div key={i} style={{ width: 34, height: 34, borderRadius: 9, border: '1px solid ' + T.line, background: T.surface, color: T.ink2, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>{ic}</div>
          ))}
        </div>
        <div style={{ flex: 1, overflow: 'hidden', padding: '24px 26px' }}>
          <div style={{ display: 'flex', alignItems: 'flex-start', gap: 14 }}>
            <div style={{ width: 26, height: 26, borderRadius: 8, flexShrink: 0, marginTop: 3, border: '2px solid #D6D3CA', background: T.surface }} />
            <div style={{ fontSize: 24, fontWeight: 700, color: T.ink, lineHeight: 1.3, letterSpacing: -0.3 }}>{sel.name}</div>
          </div>
          <div style={{ display: 'flex', gap: 10, margin: '20px 0 0', paddingLeft: 40 }}>
            <div style={{ flex: 1, background: T.surface, border: '1px solid ' + T.line, borderRadius: 12, padding: '12px 14px' }}>
              <div style={{ fontSize: 11, fontWeight: 700, color: T.ink3, textTransform: 'uppercase', letterSpacing: 0.3 }}>ช่วงวันที่</div>
              <div style={{ marginTop: 7 }}><window.StatusChip start={sel.start} end={sel.end} /></div>
            </div>
            <div style={{ flex: 1, background: T.surface, border: '1px solid ' + T.line, borderRadius: 12, padding: '12px 14px' }}>
              <div style={{ fontSize: 11, fontWeight: 700, color: T.ink3, textTransform: 'uppercase', letterSpacing: 0.3 }}>สถานะ</div>
              <div style={{ fontSize: 14, fontWeight: 700, color: window.TIME.deep, marginTop: 8 }}>กำลังทำ</div>
            </div>
          </div>
          <div style={{ paddingLeft: 40, marginTop: 22 }}>
            <div style={{ fontSize: 12, fontWeight: 700, color: T.ink2, marginBottom: 8 }}>รายละเอียดงาน</div>
            <div style={{ fontSize: 14.5, color: T.ink, lineHeight: 1.6 }}>{sel.detail}</div>
          </div>
          <div style={{ paddingLeft: 40, marginTop: 20 }}>
            <div style={{ fontSize: 12, fontWeight: 700, color: T.ink2, marginBottom: 8 }}>หมายเหตุ</div>
            <div style={{ fontSize: 14, color: T.ink2, lineHeight: 1.6, background: T.inset, borderRadius: 12, padding: '13px 15px' }}>{sel.note}</div>
          </div>
          <div style={{ display: 'flex', gap: 10, paddingLeft: 40, marginTop: 26 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '12px 20px', borderRadius: 12, background: window.SPACE.hex, color: '#fff', fontSize: 14.5, fontWeight: 700, boxShadow: '0 4px 12px rgba(42,157,111,0.3)', whiteSpace: 'nowrap' }}>
              <window.IconCheck size={17} />ทำเครื่องหมายเสร็จ
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '12px 20px', borderRadius: 12, border: '1px solid ' + T.line, background: T.surface, color: T.ink, fontSize: 14.5, fontWeight: 700 }}>
              <window.IconEdit size={16} />แก้ไข
            </div>
          </div>
        </div>
      </div>
    </React.Fragment>
  );
}

// ── Wide Gantt ─────────────────────────────────────────────────
function TimeContent() {
  const T = window.T, DAY_W = 32, ROW_H = 34, LEFT = 210;
  const start = window.addDays(window.TODAY, -6);
  const days = Array.from({ length: 34 }, (_, i) => window.addDays(start, i));
  const todayIdx = window.diffDays(window.TODAY, start);
  const trackW = days.length * DAY_W;

  const Bar = ({ s, e, color, faint, label }) => {
    if (!s && !e) return null;
    const left = Math.max(0, window.diffDays(s || e, start)) * DAY_W;
    const right = (window.diffDays(e || s, start) + 1) * DAY_W;
    const c = window.colorOf(color);
    return <div style={{ position: 'absolute', left: left + 3, width: Math.max(DAY_W - 6, right - left - 6), top: 6, height: ROW_H - 12,
      background: faint ? c.soft : c.hex, borderRadius: 7, display: 'flex', alignItems: 'center', paddingLeft: 8, fontSize: 11, fontWeight: 700, color: faint ? c.hex : '#fff', whiteSpace: 'nowrap', overflow: 'hidden' }}>{label}</div>;
  };
  const labelCell = (content, bold, indent) => (
    <div style={{ width: LEFT, flexShrink: 0, height: ROW_H, display: 'flex', alignItems: 'center', gap: 8, padding: '0 12px 0 ' + (indent ? 30 : 14) + 'px',
      borderRight: '1px solid ' + T.line, background: bold ? T.inset : T.surface, fontSize: bold ? 13 : 12.5, fontWeight: bold ? 700 : 500, color: bold ? T.ink : T.ink2, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{content}</div>
  );

  const rows = [];
  window.SEED_PROJECTS.forEach(p => {
    rows.push({ bold: true, name: p.name, color: p.color, s: p.start, e: p.end, faint: true });
    window.SEED_TASKS.filter(t => t.project === p.id && (t.start || t.end)).forEach(t => rows.push({ name: t.name, color: p.color, s: t.start, e: t.end, label: window.fmtRange(t.start, t.end) }));
  });

  return (
    <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', background: T.surface }}>
      <div style={{ display: 'flex', alignItems: 'center', padding: '16px 22px', borderBottom: '1px solid ' + T.lineSoft }}>
        <div>
          <div style={{ fontSize: 21, fontWeight: 700, color: T.ink, letterSpacing: -0.3 }}>ตารางเวลา</div>
          <div style={{ fontSize: 12, color: T.ink2, marginTop: 1 }}>ภาพรวมทั้งโครงการ · มิถุนายน 2569</div>
        </div>
        <div style={{ flex: 1 }} />
        <div style={{ display: 'flex', gap: 4, background: T.sunk, borderRadius: 11, padding: 4 }}>
          <div style={{ padding: '7px 16px', borderRadius: 8, background: T.surface, color: window.TIME.deep, fontSize: 13, fontWeight: 700, boxShadow: '0 1px 3px rgba(0,0,0,0.06)', whiteSpace: 'nowrap' }}>ไทม์ไลน์</div>
          <div style={{ padding: '7px 16px', borderRadius: 8, color: T.ink2, fontSize: 13, fontWeight: 700, whiteSpace: 'nowrap' }}>วัน</div>
        </div>
      </div>
      <div style={{ flex: 1, overflow: 'hidden', position: 'relative' }}>
        <div style={{ position: 'relative', width: LEFT + trackW }}>
          {todayIdx >= 0 && <div style={{ position: 'absolute', top: ROW_H, bottom: 0, left: LEFT + todayIdx * DAY_W + DAY_W / 2, width: 2, background: window.TIME.hex, zIndex: 1, opacity: 0.85 }} />}
          {/* header */}
          <div style={{ display: 'flex', borderBottom: '1px solid ' + T.line, position: 'relative', zIndex: 2 }}>
            {labelCell('โปรเจกต์ / งาน', true)}
            <div style={{ display: 'flex', width: trackW }}>
              {days.map((d, i) => {
                const dt = window.parseISO(d), wknd = dt.getDay() === 0 || dt.getDay() === 6, isT = d === window.TODAY, first = dt.getDate() === 1 || i === 0;
                return (
                  <div key={d} style={{ width: DAY_W, flexShrink: 0, height: ROW_H, position: 'relative', background: wknd ? T.inset : T.surface, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
                    {first && <div style={{ position: 'absolute', top: 3, left: 4, fontSize: 9, fontWeight: 700, color: T.ink3, whiteSpace: 'nowrap' }}>{window.TH_MONTH[dt.getMonth()]}</div>}
                    {isT ? <div style={{ width: 22, height: 22, borderRadius: 99, background: window.TIME.hex, color: '#fff', fontSize: 12, fontWeight: 700, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>{dt.getDate()}</div>
                         : <div style={{ fontSize: 12, fontWeight: 500, color: T.ink2 }}>{dt.getDate()}</div>}
                  </div>
                );
              })}
            </div>
          </div>
          {/* rows */}
          {rows.map((r, i) => (
            <div key={i} style={{ display: 'flex', borderBottom: '1px solid ' + T.lineSoft, background: r.bold ? T.inset : 'transparent' }}>
              {labelCell(<React.Fragment>{r.bold ? <window.Dot color={r.color} size={9} /> : null}<span style={{ overflow: 'hidden', textOverflow: 'ellipsis' }}>{r.name}</span></React.Fragment>, r.bold, !r.bold)}
              <div style={{ position: 'relative', width: trackW, height: ROW_H }}>
                <Bar s={r.s} e={r.e} color={r.color} faint={r.faint} label={r.label} />
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { SpaceContent, TimeContent });
