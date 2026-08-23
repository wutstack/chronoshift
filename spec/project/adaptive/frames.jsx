// frames.jsx — ChronoShift adaptive layouts (tablet + desktop) for Flutter spec
// Reuses tokens/icons/seed from app/data.jsx + app/ui.jsx (loaded before this).

const FONT = "'Anuphan', system-ui, sans-serif";

// ── Window chromes ─────────────────────────────────────────────
function MacChrome({ title, width, height, children }) {
  return (
    <div style={{ width, height, borderRadius: 14, overflow: 'hidden', background: window.T.bg, fontFamily: FONT,
      boxShadow: '0 0 0 1px rgba(40,34,22,0.10), 0 30px 70px rgba(40,34,22,0.30)', display: 'flex', flexDirection: 'column' }}>
      <div style={{ height: 40, flexShrink: 0, background: window.T.surface, borderBottom: '1px solid ' + window.T.line,
        display: 'flex', alignItems: 'center', padding: '0 16px', position: 'relative' }}>
        <div style={{ display: 'flex', gap: 8 }}>
          <span style={{ width: 12, height: 12, borderRadius: 99, background: '#FF5F57' }} />
          <span style={{ width: 12, height: 12, borderRadius: 99, background: '#FEBC2E' }} />
          <span style={{ width: 12, height: 12, borderRadius: 99, background: '#28C840' }} />
        </div>
        <div style={{ position: 'absolute', left: 0, right: 0, textAlign: 'center', fontSize: 13, fontWeight: 600, color: window.T.ink2, pointerEvents: 'none' }}>{title}</div>
      </div>
      <div style={{ flex: 1, minHeight: 0, display: 'flex' }}>{children}</div>
    </div>
  );
}

function WinChrome({ title, width, height, children }) {
  const ctl = (paths) => (
    <div style={{ width: 46, height: 32, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <svg width="11" height="11" viewBox="0 0 11 11" stroke={window.T.ink2} strokeWidth="1" fill="none">{paths}</svg>
    </div>
  );
  return (
    <div style={{ width, height, borderRadius: 9, overflow: 'hidden', background: window.T.bg, fontFamily: FONT,
      boxShadow: '0 0 0 1px rgba(40,34,22,0.10), 0 30px 70px rgba(40,34,22,0.30)', display: 'flex', flexDirection: 'column' }}>
      <div style={{ height: 36, flexShrink: 0, background: window.T.surface, borderBottom: '1px solid ' + window.T.line,
        display: 'flex', alignItems: 'center', padding: '0 0 0 14px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, flex: 1 }}>
          <span style={{ width: 8, height: 8, borderRadius: 99, background: window.SPACE.hex }} />
          <span style={{ fontSize: 12.5, fontWeight: 600, color: window.T.ink }}>{title}</span>
        </div>
        <div style={{ display: 'flex' }}>
          {ctl(<path d="M1 5.5h9" />)}
          {ctl(<rect x="1.5" y="1.5" width="8" height="8" />)}
          {ctl(<path d="M1.5 1.5l8 8M9.5 1.5l-8 8" />)}
        </div>
      </div>
      <div style={{ flex: 1, minHeight: 0, display: 'flex' }}>{children}</div>
    </div>
  );
}

function TabletChrome({ width, height, children }) {
  return (
    <div style={{ width, height, borderRadius: 34, background: '#1c1a16', padding: 14, fontFamily: FONT,
      boxShadow: '0 30px 70px rgba(40,34,22,0.30)', boxSizing: 'border-box', position: 'relative' }}>
      <div style={{ position: 'absolute', top: '50%', left: 7, transform: 'translateY(-50%)', width: 5, height: 5, borderRadius: 99, background: '#3a372f' }} />
      <div style={{ width: '100%', height: '100%', borderRadius: 22, overflow: 'hidden', background: window.T.bg, display: 'flex' }}>{children}</div>
    </div>
  );
}

// ── Sidebar (shared) ───────────────────────────────────────────
function Sidebar({ active, width = 248 }) {
  const T = window.T;
  const items = [
    ['space', 'งาน', window.SPACE, <window.IconList size={19} />],
    ['time', 'ตารางเวลา', window.TIME, <window.IconBars size={19} />],
    ['sub', 'ซับสคริปชัน', window.SUB, <window.IconSub size={19} />],
  ];
  return (
    <div style={{ width, flexShrink: 0, background: T.surface, borderRight: '1px solid ' + T.line,
      display: 'flex', flexDirection: 'column', padding: '18px 12px 12px' }}>
      {/* brand */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '0 8px 18px' }}>
        <div style={{ display: 'flex', gap: 5 }}>
          <span style={{ width: 13, height: 13, borderRadius: 99, background: window.SPACE.hex }} />
          <span style={{ width: 13, height: 13, borderRadius: 99, background: window.TIME.hex }} />
        </div>
        <span style={{ fontSize: 17, fontWeight: 700, color: T.ink, letterSpacing: -0.3 }}>Chrono<span style={{ color: window.TIME.hex }}>Shift</span></span>
      </div>
      {/* nav */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
        {items.map(([k, label, c, ic]) => {
          const on = active === k;
          return (
            <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 11, padding: '10px 12px', borderRadius: 11,
              background: on ? c.soft : 'transparent', color: on ? c.deep : T.ink2, fontWeight: on ? 700 : 600, fontSize: 14.5 }}>
              <span style={{ color: on ? c.hex : T.ink3, display: 'flex' }}>{ic}</span>{label}
            </div>
          );
        })}
      </div>
      {/* projects */}
      <div style={{ fontSize: 11, fontWeight: 700, color: T.ink3, letterSpacing: 0.4, textTransform: 'uppercase', padding: '20px 12px 8px' }}>โปรเจกต์</div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 1 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '8px 12px', borderRadius: 9, background: window.SPACE.soft, color: window.SPACE.deep, fontSize: 13.5, fontWeight: 700 }}>
          <window.IconInbox size={15} />ทั้งหมด
        </div>
        {window.SEED_PROJECTS.map(p => (
          <div key={p.id} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '8px 12px', borderRadius: 9, color: T.ink2, fontSize: 13.5, fontWeight: 600 }}>
            <window.Dot color={p.color} size={9} /><span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{p.name}</span>
          </div>
        ))}
      </div>
      <div style={{ flex: 1 }} />
      {/* user */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 8px', borderTop: '1px solid ' + T.lineSoft, marginTop: 8 }}>
        <div style={{ width: 34, height: 34, borderRadius: 99, background: window.SPACE.soft, color: window.SPACE.hex, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><window.IconUser size={18} /></div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 13, fontWeight: 700, color: T.ink }}>ผู้ใช้ ChronoShift</div>
          <div style={{ fontSize: 11, color: T.ink3 }}>me@email.com</div>
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { MacChrome, WinChrome, TabletChrome, Sidebar, ADAPTIVE_FONT: FONT });
