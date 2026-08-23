// sub.jsx — Subscription lens: active + cancelled, with monthly summary

function daysChipStyle(d) {
  const T = window.T;
  if (d <= 1) return { fg: window.STATUS.overdue.fg, bg: window.STATUS.overdue.bg };
  if (d <= 5) return { fg: window.STATUS.future.fg, bg: window.STATUS.future.bg };
  return { fg: T.ink2, bg: T.sunk };
}
function daysLabel(d) {
  if (d < 0) return 'เลยกำหนด';
  if (d === 0) return 'วันนี้';
  if (d === 1) return 'พรุ่งนี้';
  return `อีก ${d} วัน`;
}

function SummaryCard({ active }) {
  const T = window.T;
  const now = window.parseISO(window.TODAY);
  const monthEndISO = window.toISO(new Date(now.getFullYear(), now.getMonth() + 1, 0));
  // เงินที่จะถูกตัดจริงในเดือนปฏิทินนี้
  function chargedThisMonth(s) {
    const nb = window.parseISO(s.nextBilling);
    if (s.cycle === 'daily') {
      // รายวัน = ตัดทุกวัน → ราคา × จำนวนวันที่เหลือในเดือนนี้ (นับจากรอบบิลถัดไป หรือวันนี้)
      const startISO = window.diffDays(s.nextBilling, window.TODAY) < 0 ? window.TODAY : s.nextBilling;
      const start = window.parseISO(startISO);
      if (start.getFullYear() !== now.getFullYear() || start.getMonth() !== now.getMonth()) return 0;
      const days = window.diffDays(monthEndISO, startISO) + 1;
      return days > 0 ? s.price * days : 0;
    }
    // รายเดือน/รายปี = ตัดครั้งเดียวถ้ารอบบิลตกในเดือนนี้
    const inMonth = nb.getFullYear() === now.getFullYear() && nb.getMonth() === now.getMonth();
    return (inMonth && window.daysRemaining(s) >= 0) ? s.price : 0;
  }
  const dueList = active.map(s => ({ s, amt: chargedThisMonth(s) })).filter(x => x.amt > 0);
  const dueThisMonth = dueList.reduce((sum, x) => sum + x.amt, 0);
  const avgMonthly = active.reduce((s, x) => s + window.monthlyCost(x), 0);
  const upcoming = [...active]
    .map(s => ({ s, d: window.daysRemaining(s) }))
    .filter(x => x.d >= 0)
    .sort((a, b) => a.d - b.d)[0];
  const aBg = T.dark ? window.SUB.hex + '24' : window.SUB.soft;
  const aFg = T.dark ? '#CFC4F7' : window.SUB.deep;
  const aLine = window.SUB.hex + (T.dark ? '40' : '22');

  return (
    <div style={{
      background: aBg, borderRadius: T.rCard, padding: '15px 17px', marginBottom: 22,
      border: '1px solid ' + aLine,
    }}>
      <div style={{ fontSize: 11.5, fontWeight: 700, color: aFg, letterSpacing: 0.3, textTransform: 'uppercase', opacity: 0.85 }}>ตัดเงินจริงในเดือน{window.TH_MONTH[now.getMonth()]}</div>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 7, marginTop: 5 }}>
        <span style={{ fontSize: 30, fontWeight: 700, color: aFg, letterSpacing: -0.5, whiteSpace: 'nowrap' }}>{window.fmtMoney(dueThisMonth)}</span>
        <span style={{ flex: 1 }} />
        <span style={{ fontSize: 12.5, fontWeight: 600, color: aFg, opacity: 0.8, whiteSpace: 'nowrap' }}>{dueList.length} รายการเดือนนี้</span>
      </div>
      <div style={{ marginTop: 11, paddingTop: 11, borderTop: '1px solid ' + aLine, display: 'flex', flexDirection: 'column', gap: 7, fontSize: 12.5, color: aFg }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
          <span style={{ fontWeight: 500, whiteSpace: 'nowrap', opacity: 0.85 }}>เฉลี่ยต่อเดือน (รวมรายปี)</span>
          <span style={{ flex: 1 }} />
          <span style={{ fontWeight: 700, whiteSpace: 'nowrap' }}>{window.fmtMoney(avgMonthly)}/เดือน</span>
        </div>
        {upcoming && (
          <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <window.IconClock size={13} style={{ flexShrink: 0, opacity: 0.85 }} />
            <span style={{ fontWeight: 500, whiteSpace: 'nowrap', opacity: 0.85 }}>ตัดเงินถัดไป</span>
            <span style={{ fontWeight: 700, flex: 1, minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap', textAlign: 'right' }}>{upcoming.s.name}</span>
            <span style={{ fontWeight: 700, whiteSpace: 'nowrap' }}>· {daysLabel(upcoming.d)}</span>
          </div>
        )}
      </div>
    </div>
  );
}

function SubCard({ sub, onOpen, onToggleRenew }) {
  const T = window.T;
  const cat = window.catOf(sub.category);
  const cyc = window.CYCLE[sub.cycle];
  const cancelled = sub.status === 'cancelled';
  const isDaily = sub.cycle === 'daily';
  const d = window.daysRemaining(sub);
  const dc = daysChipStyle(d);

  return (
    <div onClick={() => onOpen(sub)} style={{
      background: T.surface, borderRadius: T.rCard, border: '1px solid ' + T.line, cursor: 'pointer',
      boxShadow: cancelled ? 'none' : T.shCard, opacity: cancelled ? 0.66 : 1, overflow: 'hidden',
    }}>
      {/* top row */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '12px 13px' }}>
        <div style={{
          width: 40, height: 40, borderRadius: 12, flexShrink: 0, background: cat.soft,
          color: cat.hex, display: 'flex', alignItems: 'center', justifyContent: 'center',
          fontSize: 18, fontWeight: 700,
        }}>{(sub.name || '?').trim().charAt(0)}</div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 15, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', textDecoration: cancelled ? 'line-through' : 'none' }}>{sub.name}</div>
          <div style={{ fontSize: 11.5, color: T.ink2, marginTop: 2, display: 'flex', alignItems: 'center', gap: 5 }}>
            <span style={{ width: 6, height: 6, borderRadius: 99, background: cat.hex, flexShrink: 0 }} />
            {cat.name} · {cyc.label}
          </div>
        </div>
        <div style={{ textAlign: 'right', flexShrink: 0 }}>
          <div style={{ fontSize: 16, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap' }}>{window.fmtMoney(sub.price, sub.currency)}</div>
          <div style={{ fontSize: 11, color: T.ink3, fontWeight: 600 }}>{cyc.per}</div>
        </div>
      </div>
      {/* meta row */}
      <div style={{
        display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap',
        padding: '9px 13px', borderTop: '1px solid ' + T.lineSoft, background: cancelled ? 'transparent' : T.inset,
      }}>
        {cancelled ? (
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5, fontSize: 11.5, fontWeight: 700, color: T.ink2, background: T.sunk, padding: '4px 9px', borderRadius: 7 }}>
            <window.IconCancel size={12} /> ยกเลิกแล้ว
          </span>
        ) : isDaily ? (
          <React.Fragment>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5, fontSize: 11.5, fontWeight: 600, color: T.ink2, whiteSpace: 'nowrap' }}>
              <window.IconRepeat size={13} /> ตัดทุกวัน
            </span>
            <span style={{ fontSize: 11.5, fontWeight: 700, color: window.SUB.deep, background: window.SUB.soft, padding: '4px 9px', borderRadius: 7, whiteSpace: 'nowrap' }}>
              ~{window.fmtMoney(sub.price * 30, sub.currency)}/เดือน
            </span>
          </React.Fragment>
        ) : (
          <React.Fragment>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5, fontSize: 11.5, fontWeight: 600, color: T.ink2 }}>
              <window.IconCal size={13} /> {window.fmtDay(sub.nextBilling)}
            </span>
            <span style={{ fontSize: 11.5, fontWeight: 700, color: dc.fg, background: dc.bg, padding: '4px 9px', borderRadius: 7, whiteSpace: 'nowrap' }}>
              {daysLabel(d)}
            </span>
          </React.Fragment>
        )}
        <span style={{ flex: 1 }} />
        <button onClick={(e) => { e.stopPropagation(); onToggleRenew(sub.id); }} style={{
          display: 'inline-flex', alignItems: 'center', gap: 4, cursor: 'pointer', border: 'none',
          fontSize: 11, fontWeight: 700, padding: '4px 9px', borderRadius: 7,
          color: sub.autoRenew ? window.SPACE.deep : T.ink3, background: sub.autoRenew ? window.SPACE.soft : T.sunk, whiteSpace: 'nowrap',
        }}>
          <window.IconRepeat size={12} /> {sub.autoRenew ? 'ต่ออัตโนมัติ' : 'ปิดต่ออายุ'}
        </button>
      </div>
    </div>
  );
}

function SubSection({ title, items, onOpen, onToggleRenew, accentCount }) {
  const T = window.T;
  if (!items.length) return null;
  return (
    <div style={{ marginBottom: 22 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '2px 4px 11px' }}>
        <span style={{ fontSize: 14.5, fontWeight: 700, color: T.ink, whiteSpace: 'nowrap' }}>{title}</span>
        <span style={{ fontSize: 11.5, fontWeight: 700, color: T.ink2, background: T.sunk, borderRadius: 99, padding: '2px 8px', minWidth: 18, textAlign: 'center' }}>{items.length}</span>
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 9 }}>
        {items.map(s => <SubCard key={s.id} sub={s} onOpen={onOpen} onToggleRenew={onToggleRenew} />)}
      </div>
    </div>
  );
}

function SubView({ subs, onOpenSub, onToggleRenew }) {
  const T = window.T;
  const active = subs.filter(s => s.status !== 'cancelled')
    .sort((a, b) => window.daysRemaining(a) - window.daysRemaining(b));
  const cancelled = subs.filter(s => s.status === 'cancelled');

  return (
    <window.RevealView style={{ flex: 1, minHeight: 0, overflowY: 'auto', padding: '0 16px 132px' }}>
      {active.length > 0 && <SummaryCard active={active} />}
      {subs.length === 0 ? (
        <div style={{ textAlign: 'center', marginTop: 70, padding: '0 30px' }}>
          <div style={{ width: 64, height: 64, borderRadius: 20, background: window.SUB.soft, display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 16px', color: window.SUB.hex }}>
            <window.IconSub size={30} />
          </div>
          <div style={{ fontSize: 15.5, fontWeight: 700, color: T.ink, marginBottom: 4 }}>ยังไม่มี Subscription</div>
          <div style={{ fontSize: 13, color: T.ink2, lineHeight: 1.5 }}>แตะปุ่ม + ด้านล่างเพื่อเพิ่มบริการที่คุณสมัครไว้</div>
        </div>
      ) : (
        <React.Fragment>
          <SubSection title="กำลังใช้งาน" items={active} onOpen={onOpenSub} onToggleRenew={onToggleRenew} />
          <SubSection title="ยกเลิกแล้ว" items={cancelled} onOpen={onOpenSub} onToggleRenew={onToggleRenew} />
        </React.Fragment>
      )}
    </window.RevealView>
  );
}

Object.assign(window, { SubView });
