// app.jsx — shell: phone frame, header, mode badge, bottom nav, state

const { useState, useEffect } = React;

// ── Minimal status bar ─────────────────────────────────────────
function StatusBar() {
  const ink = window.T.ink;
  return (
    <div style={{ height: 44, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 26px 0 30px', flexShrink: 0 }}>
      <span style={{ fontSize: 15, fontWeight: 700, color: ink, letterSpacing: 0.2 }}>9:41</span>
      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
        <svg width="18" height="11" viewBox="0 0 18 11"><g fill={ink}><rect x="0" y="7" width="3" height="4" rx="0.6"/><rect x="5" y="4.5" width="3" height="6.5" rx="0.6"/><rect x="10" y="2" width="3" height="9" rx="0.6"/><rect x="15" y="0" width="3" height="11" rx="0.6"/></g></svg>
        <svg width="22" height="11" viewBox="0 0 24 12"><rect x="0.5" y="0.5" width="20" height="11" rx="3" stroke={ink} strokeOpacity="0.4" fill="none"/><rect x="2" y="2" width="16" height="8" rx="1.6" fill={ink}/><rect x="21.5" y="3.5" width="1.8" height="5" rx="0.9" fill={ink} fillOpacity="0.4"/></svg>
      </div>
    </div>
  );
}

function ModeBadge({ mode }) {
  const c = mode === 'space' ? window.SPACE : mode === 'time' ? window.TIME : window.SUB;
  const label = mode === 'space' ? 'Space' : mode === 'time' ? 'Time' : 'Sub';
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 7, background: window.T.solid, borderRadius: 99, padding: '6px 13px 6px 11px', transition: 'background .3s' }}>
      <span style={{ width: 8, height: 8, borderRadius: 99, background: c.hex, transition: 'background .3s' }} />
      <span style={{ fontSize: 12.5, fontWeight: 700, color: window.T.solidFg, letterSpacing: 0.4 }}>{label}</span>
    </div>
  );
}

function BottomNav({ mode, onMode, onAdd, hideSub }) {
  const T = window.T;
  const ALL = [['space', 'Space', window.SPACE], ['time', 'Time', window.TIME], ['sub', 'Sub', window.SUB]];
  const MODES = hideSub ? ALL.slice(0, 2) : ALL;
  const idx = Math.max(0, MODES.findIndex(m => m[0] === mode));
  const activeC = MODES[idx][2];
  const seg = ([m, label, c]) => {
    const active = mode === m;
    return (
      <button key={m} onClick={() => { if (mode !== m) { window.haptic(12); onMode(m); } }} style={{
        flex: 1, position: 'relative', zIndex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 6, cursor: 'pointer',
        padding: '11px 0', borderRadius: 13, border: 'none', background: 'transparent',
      }}>
        <span style={{ width: 8, height: 8, borderRadius: 99, background: active ? c.hex : (T.dark ? '#5C584F' : '#C7C3B9'), transition: 'background .25s' }} />
        <span style={{ fontSize: 14, fontWeight: 700, color: active ? (T.dark ? c.hex : c.deep) : T.ink3, whiteSpace: 'nowrap', transition: 'color .25s' }}>{label}</span>
      </button>
    );
  };
  return (
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: '14px 16px calc(14px + env(safe-area-inset-bottom))', zIndex: 40,
      background: 'linear-gradient(to top, ' + T.bg + ' 58%, rgba(245,244,240,0))' }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 11 }}>
        <div style={{ flex: 1, position: 'relative', display: 'flex', background: T.surface, border: '1px solid ' + T.line, borderRadius: 17, padding: 5, boxShadow: T.shCard }}>
          <div style={{
            position: 'absolute', top: 5, bottom: 5, width: 'calc((100% - 10px) / ' + MODES.length + ')',
            left: 'calc(5px + (100% - 10px) / ' + MODES.length + ' * ' + idx + ')', borderRadius: 13, background: activeC.soft,
            transition: 'left .36s cubic-bezier(.34,1.35,.5,1), background .25s',
          }} />
          {MODES.map(seg)}
        </div>
        <button onClick={() => { window.haptic(12); onAdd(); }} style={{
          width: 56, height: 56, borderRadius: 19, flexShrink: 0, cursor: 'pointer', border: 'none',
          background: activeC.hex, color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center',
          boxShadow: '0 8px 20px ' + activeC.hex + '55', transition: 'background .3s, box-shadow .3s, transform .12s',
        }}><window.IconPlus size={26} /></button>
      </div>
    </div>
  );
}

function SubToggle({ value, onChange }) {
  const T = window.T;
  const tab = (v, label, icon) => {
    const active = value === v;
    return (
      <button onClick={() => { window.haptic(6); onChange(v); }} style={{
        flex: 1, position: 'relative', zIndex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 7, cursor: 'pointer',
        padding: '9px 0', borderRadius: 11, border: 'none', background: 'transparent',
        color: active ? (window.T.dark ? window.TIME.hex : window.TIME.deep) : T.ink2,
        fontSize: 13.5, fontWeight: 700, whiteSpace: 'nowrap', transition: 'color .25s',
      }}>{icon}{label}</button>
    );
  };
  return (
    <div style={{ position: 'relative', display: 'flex', gap: 4, margin: '2px 16px 14px', background: T.sunk, borderRadius: 14, padding: 4 }}>
      <div style={{
        position: 'absolute', top: 4, bottom: 4, width: 'calc(50% - 4px)',
        left: value === 'gantt' ? 4 : 'calc(50%)', borderRadius: 11, background: window.T.surface,
        boxShadow: '0 1px 4px rgba(40,34,22,0.08)', transition: 'left .32s cubic-bezier(.34,1.3,.5,1)',
      }} />
      {tab('gantt', 'ไทม์ไลน์', <window.IconBars size={16} />)}
      {tab('day', 'วัน', <window.IconCal size={15} />)}
    </div>
  );
}

function Splash({ onDone }) {
  const T = window.T;
  const noAnim = (typeof window.matchMedia === 'function' && window.matchMedia('(prefers-reduced-motion: reduce)').matches)
    || (typeof document !== 'undefined' && document.visibilityState === 'hidden');
  const [leaving, setLeaving] = React.useState(false);
  React.useEffect(() => {
    const t1 = setTimeout(() => setLeaving(true), 1650);
    const t2 = setTimeout(() => onDone(), 2120);
    return () => { clearTimeout(t1); clearTimeout(t2); };
  }, []);
  const dot = (color, delay) => (
    <div style={{ position: 'relative', width: 34, height: 34 }}>
      {!noAnim && <span style={{ position: 'absolute', inset: 0, borderRadius: 99, background: color, animation: `splashRing 1.6s ease-out ${delay + 300}ms infinite` }} />}
      <span style={{ position: 'absolute', inset: 0, borderRadius: 99, background: color, animation: noAnim ? 'none' : `splashDot .6s cubic-bezier(.34,1.4,.5,1) ${delay}ms backwards` }} />
    </div>
  );
  return (
    <div style={{
      position: 'absolute', inset: 0, zIndex: 200, background: T.bg,
      display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 26,
      opacity: leaving ? 0 : 1, transform: leaving ? 'scale(1.04)' : 'scale(1)',
      transition: 'opacity .46s ease, transform .46s ease', pointerEvents: leaving ? 'none' : 'auto',
    }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
        {dot(window.SPACE.hex, 0)}
        <span style={{ fontSize: 34, fontWeight: 300, color: T.ink3 }}>/</span>
        {dot(window.TIME.hex, 140)}
      </div>
      <div style={{ textAlign: 'center', animation: noAnim ? 'none' : 'splashRise .55s cubic-bezier(.22,1,.36,1) 360ms backwards' }}>
        <div style={{ fontSize: 28, fontWeight: 700, letterSpacing: -0.4, color: T.ink }}>
          Chrono<span style={{ color: window.TIME.hex }}>Shift</span>
        </div>
        <div style={{ fontSize: 13, color: T.ink2, marginTop: 6, fontWeight: 500 }}>งานและเวลา ในมุมมองเดียว</div>
      </div>
    </div>
  );
}

function Login({ onSignIn }) {
  const T = window.T;
  const [busy, setBusy] = React.useState(false);
  const signIn = () => {
    if (busy) return;
    window.haptic(12); setBusy(true);
    setTimeout(() => onSignIn(), 720);
  };
  return (
    <div style={{
      position: 'absolute', inset: 0, zIndex: 300, background: T.bg,
      display: 'flex', flexDirection: 'column', padding: '0 28px',
    }}>
      {/* brand */}
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 22 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
          <span style={{ width: 30, height: 30, borderRadius: 99, background: window.SPACE.hex }} />
          <span style={{ fontSize: 30, fontWeight: 300, color: T.ink3 }}>/</span>
          <span style={{ width: 30, height: 30, borderRadius: 99, background: window.TIME.hex }} />
        </div>
        <div style={{ textAlign: 'center' }}>
          <div style={{ fontSize: 28, fontWeight: 700, letterSpacing: -0.4, color: T.ink }}>
            Chrono<span style={{ color: window.TIME.hex }}>Shift</span>
          </div>
          <div style={{ fontSize: 13.5, color: T.ink2, marginTop: 8, fontWeight: 500, lineHeight: 1.5, maxWidth: 230 }}>จัดการงาน เวลา และค่าบริการ<br/>ในแอปเดียว</div>
        </div>
      </div>

      {/* bottom auth */}
      <div style={{ paddingBottom: 'calc(40px + env(safe-area-inset-bottom))' }}>
        <button onClick={signIn} style={{
          width: '100%', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 11,
          padding: '15px', borderRadius: T.rBtn, cursor: 'pointer', fontFamily: 'inherit',
          background: T.surface, border: '1px solid ' + T.line, boxShadow: T.shCard,
          fontSize: 15.5, fontWeight: 700, color: T.ink, opacity: busy ? 0.7 : 1, transition: 'opacity .2s',
        }}>
          <span style={{
            width: 24, height: 24, borderRadius: 7, flexShrink: 0, background: '#fff',
            border: '1px solid ' + T.line, display: 'flex', alignItems: 'center', justifyContent: 'center',
            fontSize: 15, fontWeight: 700, color: '#4574E0',
          }}>G</span>
          {busy ? 'กำลังเข้าสู่ระบบ…' : 'เข้าสู่ระบบด้วย Google'}
        </button>
        <div style={{ fontSize: 11.5, color: T.ink3, textAlign: 'center', marginTop: 16, lineHeight: 1.6, maxWidth: 280, margin: '16px auto 0' }}>
          เมื่อเข้าสู่ระบบ ถือว่าคุณยอมรับ<br/>
          <span style={{ color: T.ink2, fontWeight: 600 }}>เงื่อนไขการใช้งาน</span> และ <span style={{ color: T.ink2, fontWeight: 600 }}>นโยบายความเป็นส่วนตัว</span>
        </div>
      </div>
    </div>
  );
}

function App() {
  const [mode, setMode] = useState('space');
  const [filter, setFilter] = useState('all');
  const [sub, setSub] = useState('gantt');
  const [dayDate, setDayDate] = useState(window.TODAY);
  const [projects, setProjects] = useState(window.SEED_PROJECTS);
  const [tasks, setTasks] = useState(window.SEED_TASKS);
  const [events, setEvents] = useState(window.SEED_EVENTS);
  const [subs, setSubs] = useState(window.SEED_SUBS);
  const [sheet, setSheet] = useState({ open: false, kind: 'task', editItem: null });
  const [highlight, setHighlight] = useState(null);
  const [loggedIn, setLoggedIn] = useState(false);
  const [showSplash, setShowSplash] = useState(false);
  const [theme, setTheme] = useState('light');
  const [hideSub, setHideSub] = useState(false);
  const [settingsOpen, setSettingsOpen] = useState(false);
  window.applyTheme(theme);
  const T = window.T;

  useEffect(() => { window.appEvents = events; }, [events]);

  const closeSheet = () => setSheet(s => ({ ...s, open: false }));
  const openAdd = () => setSheet({ open: true, kind: mode === 'space' ? 'task' : mode === 'time' ? 'event' : 'sub', editItem: null });

  const toggleDone = (id) => { window.haptic(); setTasks(ts => ts.map(t => t.id === id ? { ...t, done: !t.done } : t)); };

  const saveTask = (f) => setTasks(ts => f.id ? ts.map(t => t.id === f.id ? f : t) : [...ts, { ...f, id: window.uid('t') }]);
  const saveEvent = (f) => setEvents(es => f.id ? es.map(e => e.id === f.id ? f : e) : [...es, { ...f, id: window.uid('e') }]);
  const saveProject = (f) => setProjects(ps => f.id ? ps.map(p => p.id === f.id ? f : p) : [...ps, { ...f, id: window.uid('p') }]);
  const saveSub = (f) => setSubs(ss => f.id ? ss.map(s => s.id === f.id ? f : s) : [...ss, { ...f, id: window.uid('s') }]);
  const toggleRenew = (id) => { window.haptic(); setSubs(ss => ss.map(s => s.id === id ? { ...s, autoRenew: !s.autoRenew } : s)); };

  const del = (kind, id) => {
    window.haptic(15);
    if (kind === 'task') setTasks(ts => ts.filter(t => t.id !== id));
    else if (kind === 'event') setEvents(es => es.filter(e => e.id !== id));
    else if (kind === 'sub') setSubs(ss => ss.filter(s => s.id !== id));
    else { setProjects(ps => ps.filter(p => p.id !== id)); setTasks(ts => ts.map(t => t.project === id ? { ...t, project: 'inbox' } : t)); if (filter === id) setFilter('all'); }
  };

  const jumpToProject = (pid) => {
    window.haptic(); setMode('space'); setFilter(pid); setHighlight(pid);
    setTimeout(() => setHighlight(null), 1500);
  };

  // if Sub hidden while on sub mode, fall back to space
  useEffect(() => { if (hideSub && mode === 'sub') setMode('space'); }, [hideSub, mode]);

  const titleTh = mode === 'space' ? 'งานของฉัน' : mode === 'time' ? 'ตารางเวลา' : 'ซับสคริปชัน';
  const subTh = mode === 'space' ? 'จัดกลุ่มตามโปรเจกต์' : mode === 'time' ? (sub === 'gantt' ? 'ภาพรวมทั้งโครงการ' : 'นัดหมายรายวัน') : 'บริการที่สมัครไว้';

  return (
    <div style={{ width: 390, height: 844, background: '#1c1a16', borderRadius: 46, padding: 4, boxShadow: '0 50px 110px rgba(40,34,22,0.34), 0 0 0 1px rgba(0,0,0,0.06)' }}>
      <div key={'screen-' + theme} style={{ width: '100%', height: '100%', background: T.bg, borderRadius: 42, overflow: 'hidden', position: 'relative', display: 'flex', flexDirection: 'column' }}>
        <StatusBar />
        {/* header */}
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 11, padding: '4px 16px 12px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 11, minWidth: 0 }}>
            <button onClick={() => { window.haptic(8); setSettingsOpen(true); }} aria-label="ตั้งค่า" style={{
              width: 40, height: 40, borderRadius: 99, flexShrink: 0, cursor: 'pointer', padding: 0,
              border: '1px solid ' + T.line, background: window.SPACE.soft, color: window.SPACE.hex,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}><window.IconUser size={21} /></button>
            <div style={{ minWidth: 0 }}>
              <div style={{ fontSize: 24, fontWeight: 700, color: T.ink, letterSpacing: -0.4, whiteSpace: 'nowrap' }}>{titleTh}</div>
              <div style={{ fontSize: 12, color: T.ink2, marginTop: 1, fontWeight: 500, whiteSpace: 'nowrap' }}>{subTh}</div>
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexShrink: 0 }}>
            {mode === 'space' && (
              <button onClick={() => { window.haptic(6); setSheet({ open: true, kind: 'project', editItem: null }); }} style={{
                display: 'flex', alignItems: 'center', gap: 4, cursor: 'pointer', whiteSpace: 'nowrap',
                padding: '6px 12px 6px 9px', borderRadius: 99, fontSize: 12.5, fontWeight: 700,
                border: 'none', background: window.SPACE.soft, color: window.SPACE.deep,
              }}><window.IconPlus size={14} /> โปรเจกต์</button>
            )}
            <ModeBadge mode={mode} />
          </div>
        </div>

        {mode === 'time' && <SubToggle value={sub} onChange={setSub} />}

        <window.RevealView key={mode} style={{ flex: 1, display: 'flex', flexDirection: 'column', minHeight: 0 }}>
          {mode === 'space'
            ? <window.SpaceView projects={projects} tasks={tasks} filter={filter} onFilter={setFilter}
                onToggleDone={toggleDone} onOpenTask={(t) => setSheet({ open: true, kind: 'task', editItem: t })}
                onEditProject={(p) => setSheet({ open: true, kind: 'project', editItem: p })} highlight={highlight} />
            : mode === 'time'
            ? <window.TimeView projects={projects} tasks={tasks} events={events} sub={sub}
                dayDate={dayDate} onDate={setDayDate} onJumpToProject={jumpToProject}
                onOpenEvent={(e) => setSheet({ open: true, kind: 'event', editItem: e })} />
            : <window.SubView subs={subs} onOpenSub={(s) => setSheet({ open: true, kind: 'sub', editItem: s })}
                onToggleRenew={toggleRenew} />}
        </window.RevealView>

        <BottomNav mode={mode} onMode={setMode} onAdd={openAdd} hideSub={hideSub} />

        <window.SettingsSheet open={settingsOpen} theme={theme} hideSub={hideSub}
          onClose={() => setSettingsOpen(false)} onTheme={setTheme} onHideSub={setHideSub}
          onLogout={() => { setSettingsOpen(false); setLoggedIn(false); }} />

        <window.AddSheet open={sheet.open} kind={sheet.kind} editItem={sheet.editItem} projects={projects}
          ctx={mode} defaultDate={dayDate} defaultProject={mode === 'space' && filter !== 'all' ? filter : null}
          onClose={closeSheet} onSaveTask={saveTask} onSaveEvent={saveEvent} onSaveProject={saveProject} onSaveSub={saveSub} onDelete={del} />

        {/* home indicator */}
        <div style={{ position: 'absolute', bottom: 8, left: 0, right: 0, display: 'flex', justifyContent: 'center', pointerEvents: 'none', zIndex: 50 }}>
          <div style={{ width: 134, height: 5, borderRadius: 99, background: 'rgba(40,34,22,0.22)' }} />
        </div>

        {showSplash && <Splash onDone={() => setShowSplash(false)} />}
        {!loggedIn && <Login onSignIn={() => { setLoggedIn(true); setShowSplash(true); }} />}
      </div>
    </div>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
