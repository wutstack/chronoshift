// ui.jsx — shared icons, primitives, haptics

// Light haptic that respects reduced-motion
function haptic(ms = 8) {
  try {
    const reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (!reduce && navigator.vibrate) navigator.vibrate(ms);
  } catch (e) {}
}

// ── Icons (stroke, currentColor) ───────────────────────────────
const Icon = ({ d, size = 20, sw = 1.7, fill = 'none', children, style }) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill={fill} stroke="currentColor"
       strokeWidth={sw} strokeLinecap="round" strokeLinejoin="round" style={style}>
    {d ? <path d={d} /> : children}
  </svg>
);
const IconPlus   = (p) => <Icon {...p} d="M12 5v14M5 12h14" sw={2.2} />;
const IconCheck  = (p) => <Icon {...p} d="M4 12.5l5 5 11-12" sw={2.4} />;
const IconMic    = (p) => <Icon {...p}><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0014 0M12 18v3"/></Icon>;
const IconVideo  = (p) => <Icon {...p}><rect x="3" y="6" width="13" height="12" rx="2.5"/><path d="M16 10l5-3v10l-5-3z"/></Icon>;
const IconWalk   = (p) => <Icon {...p}><circle cx="13" cy="4" r="1.6"/><path d="M11 21l1.5-6L9 12V8l5-1 2 4 3 1M12.5 15L9 21"/></Icon>;
const IconPin    = (p) => <Icon {...p}><path d="M12 21s7-6.3 7-11a7 7 0 10-14 0c0 4.7 7 11 7 11z"/><circle cx="12" cy="10" r="2.4"/></Icon>;
const IconChevL  = (p) => <Icon {...p} d="M15 5l-7 7 7 7" sw={2} />;
const IconChevR  = (p) => <Icon {...p} d="M9 5l7 7-7 7" sw={2} />;
const IconClock  = (p) => <Icon {...p}><circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/></Icon>;
const IconWarn   = (p) => <Icon {...p}><path d="M12 3.5L21 19H3z"/><path d="M12 10v4M12 16.5v.5"/></Icon>;
const IconTrash  = (p) => <Icon {...p}><path d="M4 7h16M9 7V5h6v2M6 7l1 13h10l1-13"/></Icon>;
const IconInbox  = (p) => <Icon {...p}><path d="M4 13l2.5-7h11L20 13v5a1 1 0 01-1 1H5a1 1 0 01-1-1z"/><path d="M4 13h4l1.5 2.5h5L16 13h4"/></Icon>;
const IconCal    = (p) => <Icon {...p}><rect x="4" y="5" width="16" height="16" rx="2.5"/><path d="M4 9.5h16M8 3v4M16 3v4"/></Icon>;
const IconList   = (p) => <Icon {...p}><path d="M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01"/></Icon>;
const IconBars   = (p) => <Icon {...p}><path d="M4 7h9M4 12h14M4 17h6"/></Icon>;
const IconEdit   = (p) => <Icon {...p}><path d="M14.5 5.5l4 4M4 20l1-4L16 5a2.1 2.1 0 013 3L8 19z"/></Icon>;
const IconNote   = (p) => <Icon {...p}><path d="M7 4h10a1 1 0 011 1v14a1 1 0 01-1 1H7a1 1 0 01-1-1V5a1 1 0 011-1z"/><path d="M9 9h6M9 12.5h6M9 16h3.5"/></Icon>;
const IconRepeat = (p) => <Icon {...p}><path d="M17 3.5l3 3-3 3"/><path d="M20 6.5H9a5 5 0 00-5 5"/><path d="M7 20.5l-3-3 3-3"/><path d="M4 17.5h11a5 5 0 005-5"/></Icon>;
const IconCard   = (p) => <Icon {...p}><rect x="3" y="6" width="18" height="12" rx="2.5"/><path d="M3 10h18"/></Icon>;
const IconSub    = (p) => <Icon {...p}><rect x="3.5" y="5" width="17" height="14" rx="3"/><path d="M3.5 9.5h17M8 14.5h4"/></Icon>;
const IconCancel = (p) => <Icon {...p}><circle cx="12" cy="12" r="8.5"/><path d="M8.5 8.5l7 7"/></Icon>;
const IconUser   = (p) => <Icon {...p}><circle cx="12" cy="8.5" r="3.7"/><path d="M5 20a7 7 0 0114 0"/></Icon>;
const IconSun    = (p) => <Icon {...p}><circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M4.5 4.5l1.4 1.4M18.1 18.1l1.4 1.4M2.5 12h2M19.5 12h2M4.5 19.5l1.4-1.4M18.1 5.9l1.4-1.4"/></Icon>;
const IconMoon   = (p) => <Icon {...p}><path d="M20 13.5A8 8 0 119.5 4a6.5 6.5 0 0010.5 9.5z"/></Icon>;
const IconLogout = (p) => <Icon {...p}><path d="M14 20H6a1 1 0 01-1-1V5a1 1 0 011-1h8M16 15l4-3-4-3M9 12h11"/></Icon>;

// ── Project dot ────────────────────────────────────────────────
function Dot({ color, size = 9, ring = false, style }) {
  const c = window.colorOf(color).hex;
  return <span style={{
    width: size, height: size, borderRadius: 99, background: c,
    display: 'inline-block', flexShrink: 0,
    boxShadow: ring ? `0 0 0 3px ${window.colorOf(color).soft}` : 'none',
    ...style,
  }} />;
}

// ── Date status chip ───────────────────────────────────────────
function StatusChip({ start, end, dim = false }) {
  const label = window.fmtRange(start, end);
  const st = window.STATUS[window.dateStatus(start, end)];
  const text = label || st.label;
  return (
    <span style={{
      display: 'inline-flex', alignItems: 'center', gap: 5,
      fontSize: 11.5, fontWeight: 600, lineHeight: 1,
      padding: '5px 9px', borderRadius: 8,
      color: dim ? '#B7B4AC' : st.fg, background: dim ? '#F1EFE9' : st.bg,
      whiteSpace: 'nowrap',
    }}>
      <span style={{ width: 5, height: 5, borderRadius: 99, background: dim ? '#CCC8BF' : st.fg }} />
      {text}
    </span>
  );
}

// ── Bottom sheet shell ─────────────────────────────────────────
function Sheet({ open, onClose, children, height = 'auto' }) {
  const [mounted, setMounted] = React.useState(open);
  React.useEffect(() => {
    if (open) setMounted(true);
    else { const t = setTimeout(() => setMounted(false), 260); return () => clearTimeout(t); }
  }, [open]);
  if (!mounted && !open) return null;
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 90 }}>
      <div onClick={onClose} style={{
        position: 'absolute', inset: 0, background: 'rgba(35,33,28,0.34)',
        opacity: open ? 1 : 0, transition: 'opacity .28s ease',
        backdropFilter: 'blur(3px)', WebkitBackdropFilter: 'blur(3px)',
      }} />
      <div style={{
        position: 'absolute', left: 0, right: 0, bottom: 0,
        background: window.T.surface, borderTopLeftRadius: window.T.rSheet, borderTopRightRadius: window.T.rSheet,
        transform: open ? 'translateY(0)' : 'translateY(102%)',
        transition: 'transform .42s cubic-bezier(.34,1.3,.5,1)',
        maxHeight: '90%', display: 'flex', flexDirection: 'column',
        boxShadow: window.T.shRaise,
      }}>
        <div onClick={onClose} style={{ padding: '11px 0 3px', display: 'flex', justifyContent: 'center', cursor: 'grab' }}>
          <div style={{ width: 40, height: 5, borderRadius: 99, background: '#E2DFD7' }} />
        </div>
        {children}
      </div>
    </div>
  );
}

// ── Toggle switch ──────────────────────────────────────────────
function Switch({ on, onChange, color }) {
  const c = color || window.SPACE.hex;
  return (
    <button onClick={(e) => { e.stopPropagation(); window.haptic(8); onChange(!on); }} style={{
      width: 44, height: 26, borderRadius: 99, border: 'none', cursor: 'pointer', padding: 0,
      background: on ? c : (window.T.dark ? '#4A463E' : '#D9D6CD'), position: 'relative', flexShrink: 0, transition: 'background .22s',
    }}>
      <span style={{
        position: 'absolute', top: 3, left: on ? 21 : 3, width: 20, height: 20, borderRadius: 99,
        background: '#fff', boxShadow: '0 1px 3px rgba(0,0,0,0.2)', transition: 'left .22s cubic-bezier(.34,1.4,.5,1)',
      }} />
    </button>
  );
}

// ── Drag-to-scroll (mouse + touch); suppresses click after a drag ──
function useDragScroll(ref) {
  React.useEffect(() => {
    const el = ref.current; if (!el) return;
    let down = false, sx = 0, sy = 0, sl = 0, st = 0, moved = false;
    const onDown = (e) => { down = true; moved = false; sx = e.clientX; sy = e.clientY; sl = el.scrollLeft; st = el.scrollTop; };
    const onMove = (e) => {
      if (!down) return;
      const dx = e.clientX - sx, dy = e.clientY - sy;
      if (Math.abs(dx) > 4 || Math.abs(dy) > 4) { moved = true; el.style.cursor = 'grabbing'; }
      el.scrollLeft = sl - dx; el.scrollTop = st - dy;
    };
    const onUp = () => { down = false; el.style.cursor = 'grab'; };
    const onClickCap = (e) => { if (moved) { e.stopPropagation(); e.preventDefault(); moved = false; } };
    el.addEventListener('pointerdown', onDown);
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
    el.addEventListener('click', onClickCap, true);
    return () => {
      el.removeEventListener('pointerdown', onDown);
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
      el.removeEventListener('click', onClickCap, true);
    };
  }, []);
}

// ── Reveal (mount-safe entrance; never leaves content hidden) ──
function useReveal() {
  // If the document is hidden at mount (backgrounded tab, print, capture),
  // animation timelines/timers are throttled — so show content immediately.
  const [on, setOn] = React.useState(() =>
    typeof document === 'undefined' || document.visibilityState === 'hidden');
  React.useEffect(() => {
    if (on) return;
    const t = setTimeout(() => setOn(true), 16);
    const vis = () => { if (document.visibilityState === 'hidden') setOn(true); };
    document.addEventListener('visibilitychange', vis);
    return () => { clearTimeout(t); document.removeEventListener('visibilitychange', vis); };
  }, []);
  return on;
}
function RevealView({ children, style, delay = 0 }) {
  const on = useReveal();
  return (
    <div style={{
      ...style,
      opacity: on ? 1 : 0,
      transform: on ? 'none' : 'translateY(9px)',
      transition: `opacity .4s cubic-bezier(.22,1,.36,1) ${delay}ms, transform .42s cubic-bezier(.22,1,.36,1) ${delay}ms`,
    }}>{children}</div>
  );
}

Object.assign(window, {
  haptic, Icon, IconPlus, IconCheck, IconMic, IconVideo, IconWalk, IconPin,
  IconChevL, IconChevR, IconClock, IconWarn, IconTrash, IconInbox, IconCal, IconList, IconBars, IconEdit, IconNote,
  IconRepeat, IconCard, IconSub, IconCancel, IconUser, IconSun, IconMoon, IconLogout,
  Dot, StatusChip, Sheet, Switch, useReveal, RevealView, useDragScroll,
});
