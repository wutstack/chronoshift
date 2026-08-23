// settings.jsx — profile + settings bottom sheet

const APP_VERSION = '1.0.0';

function Row({ icon, label, sub, right, onClick, danger }) {
  const T = window.T;
  return (
    <div onClick={onClick} style={{
      display: 'flex', alignItems: 'center', gap: 13, padding: '13px 4px', cursor: onClick ? 'pointer' : 'default',
    }}>
      <div style={{
        width: 36, height: 36, borderRadius: 10, flexShrink: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
        background: danger ? window.STATUS.overdue.bg : T.inset, color: danger ? window.STATUS.overdue.fg : T.ink2,
      }}>{icon}</div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 14.5, fontWeight: 600, color: danger ? window.STATUS.overdue.fg : T.ink }}>{label}</div>
        {sub && <div style={{ fontSize: 11.5, color: T.ink2, marginTop: 1 }}>{sub}</div>}
      </div>
      {right}
    </div>
  );
}

function SettingsSheet({ open, theme, hideSub, onClose, onTheme, onHideSub, onLogout }) {
  const T = window.T;
  const divider = <div style={{ height: 1, background: T.lineSoft, margin: '2px 0' }} />;
  return (
    <window.Sheet open={open} onClose={onClose}>
      {/* profile header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 13, padding: '4px 18px 16px' }}>
        <div style={{
          width: 52, height: 52, borderRadius: 99, flexShrink: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
          background: window.SPACE.soft, color: window.SPACE.hex, fontSize: 22, fontWeight: 700,
        }}>ผ</div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 17, fontWeight: 700, color: T.ink }}>ผู้ใช้ ChronoShift</div>
          <div style={{ fontSize: 12.5, color: T.ink2, marginTop: 1 }}>me@email.com</div>
        </div>
      </div>

      <div style={{ overflowY: 'auto', padding: '0 18px 6px' }}>
        {/* appearance */}
        <div style={{ fontSize: 11, fontWeight: 700, color: T.ink2, letterSpacing: 0.4, textTransform: 'uppercase', padding: '6px 4px 8px' }}>การแสดงผล</div>
        <div style={{ display: 'flex', gap: 8, marginBottom: 6 }}>
          {[['light', 'สว่าง', <window.IconSun size={17} />], ['dark', 'มืด', <window.IconMoon size={16} />]].map(([v, lbl, ic]) => {
            const active = theme === v;
            return (
              <button key={v} onClick={() => { window.haptic(8); onTheme(v); }} style={{
                flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, cursor: 'pointer',
                padding: '14px', borderRadius: T.rBtn, fontSize: 14, fontWeight: 700, fontFamily: 'inherit',
                border: '1.5px solid ' + (active ? window.SPACE.hex : T.line),
                background: active ? window.SPACE.soft : T.surface, color: active ? window.SPACE.deep : T.ink2,
                transition: 'border-color .15s, background .15s',
              }}>{ic}{lbl}</button>
            );
          })}
        </div>

        {divider}
        {/* hide sub */}
        <Row icon={<window.IconSub size={18} />} label="ซ่อนแท็บ Subscription" sub="ซ่อนปุ่ม Sub ในแถบล่าง"
          right={<window.Switch on={hideSub} onChange={onHideSub} color={window.SUB.hex} />} />
        {divider}
        {/* version */}
        <Row icon={<window.IconClock size={18} />} label="เวอร์ชันแอป"
          right={<span style={{ fontSize: 13, fontWeight: 600, color: T.ink3 }}>{APP_VERSION}</span>} />
        {divider}
        {/* logout */}
        <Row icon={<window.IconLogout size={18} />} label="ออกจากระบบ" danger onClick={() => { window.haptic(15); onLogout(); }} />
      </div>

      <div style={{ padding: '10px 18px calc(18px + env(safe-area-inset-bottom))' }}>
        <button onClick={onClose} style={{
          width: '100%', padding: '14px', borderRadius: T.rBtn, border: '1px solid ' + T.line, cursor: 'pointer',
          fontFamily: 'inherit', fontSize: 15, fontWeight: 700, color: T.ink, background: T.inset,
        }}>เสร็จสิ้น</button>
      </div>
    </window.Sheet>
  );
}

Object.assign(window, { SettingsSheet, APP_VERSION });
