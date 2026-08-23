// sheet.jsx — Add / Edit bottom sheet: task · event · project

const fieldLabel = { fontSize: 11.5, fontWeight: 700, color: window.T.ink2, marginBottom: 8, display: 'block', letterSpacing: 0.2 };
const inputBase = {
  width: '100%', boxSizing: 'border-box', fontFamily: 'inherit',
  fontSize: 15, color: window.T.ink, background: window.T.inset,
  border: '1px solid ' + window.T.line, borderRadius: window.T.rInput, padding: '12px 13px', outline: 'none',
};
const textareaBase = {
  ...inputBase, minHeight: 64, resize: 'none', lineHeight: 1.5,
};

function Field({ label, children }) {
  return <div style={{ marginBottom: 16 }}><label style={fieldLabel}>{label}</label>{children}</div>;
}

function ProjectPicker({ projects, value, onChange, includeInbox = true }) {
  const opts = includeInbox ? [{ id: 'inbox', name: 'กล่องเข้า', color: 'inbox' }, ...projects] : projects;
  return (
    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
      {opts.map(p => {
        const active = value === p.id; const c = window.colorOf(p.color === 'inbox' ? undefined : p.color);
        return (
          <button key={p.id} onClick={() => { window.haptic(5); onChange(p.id); }} style={{
            display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer',
            padding: '8px 13px', borderRadius: 99, fontSize: 13, fontWeight: 600, whiteSpace: 'nowrap',
            border: '1.5px solid ' + (active ? c.hex : window.T.line),
            background: active ? c.soft : window.T.surface, color: active ? c.hex : window.T.ink2,
            transition: 'border-color .15s, background .15s',
          }}>
            {p.id === 'inbox' ? <window.IconInbox size={13} /> : <window.Dot color={p.color} size={8} />}
            {p.name}
          </button>
        );
      })}
    </div>
  );
}

function CategoryPicker({ value, onChange }) {
  return (
    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
      {window.SUB_CATEGORIES.map(c => {
        const active = value === c.id;
        return (
          <button key={c.id} onClick={() => { window.haptic(5); onChange(c.id); }} style={{
            display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer',
            padding: '8px 13px', borderRadius: 99, fontSize: 13, fontWeight: 600, whiteSpace: 'nowrap',
            border: '1.5px solid ' + (active ? c.hex : window.T.line),
            background: active ? c.soft : window.T.surface, color: active ? c.hex : window.T.ink2,
            transition: 'border-color .15s, background .15s',
          }}>
            <span style={{ width: 8, height: 8, borderRadius: 99, background: c.hex }} />{c.name}
          </button>
        );
      })}
    </div>
  );
}

function Segmented({ options, value, onChange, accent }) {
  const c = accent || window.SUB.hex;
  return (
    <div style={{ display: 'flex', gap: 8 }}>
      {options.map(([v, lbl]) => {
        const active = value === v;
        return (
          <button key={v} onClick={() => { window.haptic(5); onChange(v); }} style={{
            flex: 1, cursor: 'pointer', padding: '11px', borderRadius: window.T.rInput, fontSize: 13.5, fontWeight: 600,
            border: '1.5px solid ' + (active ? c : window.T.line),
            background: active ? c + '14' : window.T.surface, color: active ? c : window.T.ink2,
            transition: 'border-color .15s, background .15s',
          }}>{lbl}</button>
        );
      })}
    </div>
  );
}

function MicInput({ value, onChange, placeholder, autoFocus }) {
  const [listening, setListening] = React.useState(false);
  return (
    <div style={{ position: 'relative' }}>
      <input autoFocus={autoFocus} value={value} onChange={e => onChange(e.target.value)}
        placeholder={listening ? 'กำลังฟัง…' : placeholder}
        style={{ ...inputBase, paddingRight: 46 }} />
      <button onClick={() => { window.haptic(); setListening(l => !l); }} style={{
        position: 'absolute', right: 7, top: '50%', transform: 'translateY(-50%)',
        width: 32, height: 32, borderRadius: 9, cursor: 'pointer', border: 'none',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
        background: listening ? window.STATUS.overdue.bg : 'transparent', color: listening ? window.STATUS.overdue.fg : window.T.ink3,
        animation: listening ? 'pulseMic 1s infinite' : 'none',
      }}><window.IconMic size={18} /></button>
    </div>
  );
}

function SaveBar({ onSave, onDelete, disabled, label }) {
  return (
    <div style={{ display: 'flex', gap: 10, padding: '8px 18px calc(18px + env(safe-area-inset-bottom))' }}>
      {onDelete && (
        <button onClick={onDelete} style={{
          width: 54, flexShrink: 0, borderRadius: window.T.rBtn, border: '1px solid #EFC9C2', background: window.STATUS.overdue.bg,
          color: window.STATUS.overdue.fg, cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center',
        }}><window.IconTrash size={19} /></button>
      )}
      <button onClick={disabled ? null : onSave} style={{
        flex: 1, padding: '15px', borderRadius: window.T.rBtn, border: 'none', cursor: disabled ? 'default' : 'pointer',
        fontFamily: 'inherit', fontSize: 15.5, fontWeight: 700, color: disabled ? window.T.ink3 : window.T.solidFg,
        background: disabled ? window.T.sunk : window.T.solid, transition: 'background .2s',
      }}>{label}</button>
    </div>
  );
}

function AddSheet({ open, kind, editItem, projects, defaultDate, defaultProject, ctx,
  onClose, onSaveTask, onSaveEvent, onSaveProject, onSaveSub, onDelete }) {
  const isEdit = !!editItem;
  const [form, setForm] = React.useState({});
  const [confirm, setConfirm] = React.useState(null); // conflict confirm payload
  const set = (k, v) => setForm(f => ({ ...f, [k]: v }));

  React.useEffect(() => {
    if (!open) return;
    setConfirm(null);
    if (kind === 'task') {
      setForm(editItem ? { ...editItem } : { name: '', project: defaultProject || 'inbox', start: window.TODAY, end: window.TODAY, done: false, detail: '', note: '' });
    } else if (kind === 'event') {
      setForm(editItem ? { ...editItem } : { title: '', project: projects[0]?.id || 'inbox', date: defaultDate || window.TODAY, start: '09:00', end: '10:00', type: 'online', link: '', travel: 30 });
    } else if (kind === 'project') {
      setForm(editItem ? { ...editItem } : { name: '', color: 'green', start: window.TODAY, end: window.addDays(window.TODAY, 14) });
    } else if (kind === 'sub') {
      setForm(editItem ? { ...editItem } : { name: '', category: 'entertain', cycle: 'monthly', price: 0, currency: '฿', nextBilling: window.addDays(window.TODAY, 30), payment: '', account: '', autoRenew: true, note: '', status: 'active' });
    }
  }, [open, kind, editItem]);

  const title = { task: isEdit ? 'แก้ไขงาน' : 'งานใหม่', event: isEdit ? 'แก้ไขนัดหมาย' : 'นัดหมายใหม่', project: isEdit ? 'แก้ไขโปรเจกต์' : 'โปรเจกต์ใหม่', sub: isEdit ? 'แก้ไข Subscription' : 'Subscription ใหม่' }[kind];
  const accent = kind === 'sub' ? window.SUB : (ctx === 'time' ? window.TIME : window.SPACE);

  const doSaveEvent = (force) => {
    // conflict check vs other events same date
    const others = window.appEvents.filter(e => e.id !== form.id && e.date === form.date);
    const mine = window.busyInterval(form);
    const hit = others.find(e => window.overlaps(mine, window.busyInterval(e)));
    if (hit && !force) { setConfirm(hit.title); return; }
    onSaveEvent(form); onClose();
  };

  const valid = kind === 'project' ? (form.name || '').trim() : kind === 'event' ? (form.title || '').trim() : (form.name || '').trim();
  return (
    <window.Sheet open={open} onClose={onClose}>
      <div style={{ padding: '4px 18px 12px', display: 'flex', alignItems: 'center', gap: 9 }}>
        <span style={{ width: 9, height: 9, borderRadius: 99, background: accent.hex }} />
        <span style={{ fontSize: 19, fontWeight: 700, color: window.T.ink, whiteSpace: 'nowrap', letterSpacing: -0.2 }}>{title}</span>
      </div>
      <div style={{ overflowY: 'auto', padding: '6px 18px 6px' }}>
        {kind === 'task' && (
          <React.Fragment>
            <Field label="ชื่องาน"><MicInput autoFocus value={form.name || ''} onChange={v => set('name', v)} placeholder="เช่น ออกแบบหน้าแรก" /></Field>
            <Field label="โปรเจกต์"><ProjectPicker projects={projects} value={form.project} onChange={v => set('project', v)} /></Field>
            <div style={{ display: 'flex', gap: 12 }}>
              <Field label="วันเริ่ม"><input type="date" value={form.start || ''} onChange={e => set('start', e.target.value)} style={inputBase} /></Field>
              <Field label="วันจบ"><input type="date" value={form.end || ''} onChange={e => set('end', e.target.value)} style={inputBase} /></Field>
            </div>
            <Field label="รายละเอียดงาน"><textarea value={form.detail || ''} onChange={e => set('detail', e.target.value)} placeholder="สิ่งที่ต้องทำในงานนี้…" style={textareaBase} /></Field>
            <Field label="หมายเหตุ"><textarea value={form.note || ''} onChange={e => set('note', e.target.value)} placeholder="โน้ตเพิ่มเติม เช่น สิ่งที่ต้องรอ หรือลิงก์อ้างอิง" style={textareaBase} /></Field>
          </React.Fragment>
        )}
        {kind === 'event' && (
          <React.Fragment>
            <Field label="ชื่อนัดหมาย"><MicInput autoFocus value={form.title || ''} onChange={v => set('title', v)} placeholder="เช่น พบลูกค้า" /></Field>
            <Field label="โปรเจกต์"><ProjectPicker projects={projects} value={form.project} onChange={v => set('project', v)} includeInbox={false} /></Field>
            <Field label="วันที่"><input type="date" value={form.date || ''} onChange={e => set('date', e.target.value)} style={inputBase} /></Field>
            <div style={{ display: 'flex', gap: 12 }}>
              <Field label="เวลาเริ่ม"><input type="time" value={form.start || ''} onChange={e => set('start', e.target.value)} style={inputBase} /></Field>
              <Field label="เวลาจบ"><input type="time" value={form.end || ''} onChange={e => set('end', e.target.value)} style={inputBase} /></Field>
            </div>
            <Field label="ประเภท">
              <div style={{ display: 'flex', gap: 8 }}>
                {[['online', 'ออนไลน์', <window.IconVideo size={15} />], ['onsite', 'ออนไซต์', <window.IconPin size={14} />]].map(([v, lbl, ic]) => (
                  <button key={v} onClick={() => set('type', v)} style={{
                    flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 6, cursor: 'pointer',
                    padding: '11px', borderRadius: window.T.rInput, fontSize: 13.5, fontWeight: 600,
                    border: '1.5px solid ' + (form.type === v ? window.TIME.hex : window.T.line),
                    background: form.type === v ? window.TIME.soft : window.T.surface, color: form.type === v ? window.TIME.deep : window.T.ink2,
                    transition: 'border-color .15s, background .15s',
                  }}>{ic}{lbl}</button>
                ))}
              </div>
            </Field>
            {form.type === 'online' && (
              <Field label="ลิงก์ประชุม"><input value={form.link || ''} onChange={e => set('link', e.target.value)} placeholder="https://…" style={inputBase} /></Field>
            )}
            {form.type === 'onsite' && (
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 12.5, color: window.T.ink2, background: window.T.inset, borderRadius: 11, padding: '10px 12px', marginBottom: 4 }}>
                <window.IconWalk size={16} /> ล็อกเวลาเดินทาง
                <input type="number" min="0" value={form.travel} onChange={e => set('travel', +e.target.value)} style={{ ...inputBase, width: 56, padding: '6px 8px', textAlign: 'center' }} /> นาทีก่อนนัด
              </div>
            )}
          </React.Fragment>
        )}
        {kind === 'project' && (
          <React.Fragment>
            <Field label="ชื่อโปรเจกต์"><MicInput autoFocus value={form.name || ''} onChange={v => set('name', v)} placeholder="เช่น รีแบรนด์เว็บไซต์" /></Field>
            <Field label="สี">
              <div style={{ display: 'flex', gap: 12, alignItems: 'center', flexWrap: 'wrap' }}>
                {window.PROJECT_COLORS.map(c => (
                  <button key={c.id} onClick={() => { window.haptic(5); set('color', c.id); }} style={{
                    width: 36, height: 36, borderRadius: 99, cursor: 'pointer', background: c.hex, border: 'none',
                    transform: form.color === c.id ? 'scale(1.05)' : 'scale(1)', transition: 'transform .15s, box-shadow .15s',
                    boxShadow: form.color === c.id ? `0 0 0 3px ${window.T.surface}, 0 0 0 5px ${c.hex}` : 'none',
                  }} />
                ))}
                {(() => {
                  const custom = typeof form.color === 'string' && form.color.charAt(0) === '#';
                  return (
                    <label style={{
                      position: 'relative', width: 36, height: 36, borderRadius: 99, cursor: 'pointer', flexShrink: 0,
                      display: 'flex', alignItems: 'center', justifyContent: 'center',
                      background: custom ? form.color : 'conic-gradient(from 0deg, #E883A8, #DDA63C, #34A878, #2BB0A4, #4574E0, #8E7BE8, #E883A8)',
                      transform: custom ? 'scale(1.05)' : 'scale(1)', transition: 'transform .15s',
                      boxShadow: custom ? `0 0 0 3px ${window.T.surface}, 0 0 0 5px ${form.color}` : 'none',
                    }}>
                      {!custom && <window.IconPlus size={15} style={{ color: '#fff', filter: 'drop-shadow(0 0 1px rgba(0,0,0,0.4))' }} />}
                      <input type="color" value={custom ? form.color : '#7B61E0'}
                        onChange={e => { window.haptic(5); set('color', e.target.value); }}
                        style={{ position: 'absolute', inset: 0, opacity: 0, cursor: 'pointer', width: '100%', height: '100%' }} />
                    </label>
                  );
                })()}
              </div>
            </Field>
            <div style={{ display: 'flex', gap: 12 }}>
              <Field label="วันเริ่ม"><input type="date" value={form.start || ''} onChange={e => set('start', e.target.value)} style={inputBase} /></Field>
              <Field label="วันจบ"><input type="date" value={form.end || ''} onChange={e => set('end', e.target.value)} style={inputBase} /></Field>
            </div>
          </React.Fragment>
        )}

        {kind === 'sub' && (
          <React.Fragment>
            <Field label="ชื่อบริการ"><MicInput autoFocus value={form.name || ''} onChange={v => set('name', v)} placeholder="เช่น สตรีมมิ่งหนัง" /></Field>
            <Field label="หมวดหมู่"><CategoryPicker value={form.category} onChange={v => set('category', v)} /></Field>
            <Field label="รอบบิล"><Segmented options={[['daily','รายวัน'],['monthly','รายเดือน'],['yearly','รายปี']]} value={form.cycle} onChange={v => set('cycle', v)} /></Field>
            <div style={{ display: 'flex', gap: 12 }}>
              <div style={{ flex: 2 }}><Field label="ราคา"><input type="number" min="0" value={form.price} onChange={e => set('price', +e.target.value)} placeholder="0" style={inputBase} /></Field></div>
              <div style={{ flex: 1 }}><Field label="สกุลเงิน">
                <select value={form.currency} onChange={e => set('currency', e.target.value)} style={{ ...inputBase, appearance: 'none', WebkitAppearance: 'none' }}>
                  <option value="฿">฿ บาท</option><option value="$">$ USD</option><option value="€">€ EUR</option>
                </select>
              </Field></div>
            </div>
            <Field label="วันตัดเงินรอบถัดไป">
              <input type="date" value={form.nextBilling || ''} onChange={e => set('nextBilling', e.target.value)} style={inputBase} />
              {form.nextBilling && (() => {
                const dr = window.diffDays(form.nextBilling, window.TODAY);
                return <div style={{ fontSize: 12, color: window.SUB.deep, marginTop: 7, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 5 }}>
                  <window.IconClock size={13} /> {dr < 0 ? `เลยมาแล้ว ${-dr} วัน` : dr === 0 ? 'ตัดเงินวันนี้' : `เหลืออีก ${dr} วัน`}
                </div>;
              })()}
            </Field>
            <Field label="ช่องทางชำระเงิน"><input value={form.payment || ''} onChange={e => set('payment', e.target.value)} placeholder="เช่น บัตรเครดิต ••4242 / PromptPay" style={inputBase} /></Field>
            <Field label="บัญชี / อีเมลที่ผูกไว้"><input value={form.account || ''} onChange={e => set('account', e.target.value)} placeholder="เช่น me@email.com" style={inputBase} /></Field>
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, background: window.T.inset, borderRadius: window.T.rInput, padding: '12px 14px', marginBottom: 16 }}>
              <window.IconRepeat size={18} style={{ color: window.T.ink2 }} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 600, color: window.T.ink }}>ต่ออายุอัตโนมัติ</div>
                <div style={{ fontSize: 11.5, color: window.T.ink2 }}>{form.autoRenew ? 'จะถูกตัดเงินอัตโนมัติเมื่อครบรอบ' : 'จะไม่ต่อให้อัตโนมัติ'}</div>
              </div>
              <window.Switch on={!!form.autoRenew} onChange={v => set('autoRenew', v)} color={window.SUB.hex} />
            </div>
            <Field label="หมายเหตุ / การแชร์ค่าบริการ"><textarea value={form.note || ''} onChange={e => set('note', e.target.value)} placeholder="เช่น แชร์กับเพื่อน 4 คน, เตือนยกเลิกก่อนทดลองใช้หมด" style={textareaBase} /></Field>
            <Field label="สถานะ"><Segmented options={[['active','กำลังใช้งาน'],['cancelled','ยกเลิกแล้ว']]} value={form.status} onChange={v => set('status', v)} /></Field>
          </React.Fragment>
        )}

        {confirm && (
          <div style={{ background: window.STATUS.overdue.bg, border: '1px solid #EFC9C2', borderRadius: 14, padding: '13px 15px', marginTop: 4 }}>
            <div style={{ fontSize: 13.5, fontWeight: 700, color: window.STATUS.overdue.fg, display: 'flex', alignItems: 'center', gap: 6 }}>
              <window.IconWarn size={15} /> ชนกับ "{confirm}"
            </div>
            <div style={{ fontSize: 12.5, color: '#9A6A60', margin: '7px 0 11px', lineHeight: 1.5 }}>เวลานี้ทับกับนัดเดิม ต้องการบันทึกซ้อนหรือไม่?</div>
            <div style={{ display: 'flex', gap: 8 }}>
              <button onClick={() => setConfirm(null)} style={{ flex: 1, padding: '10px', borderRadius: 11, border: '1px solid #E6C7C7', background: window.T.surface, color: '#9A6A60', fontWeight: 700, fontSize: 13, cursor: 'pointer', fontFamily: 'inherit' }}>ยกเลิก</button>
              <button onClick={() => doSaveEvent(true)} style={{ flex: 1, padding: '10px', borderRadius: 11, border: 'none', background: window.STATUS.overdue.fg, color: '#fff', fontWeight: 700, fontSize: 13, cursor: 'pointer', fontFamily: 'inherit' }}>บันทึกซ้อน</button>
            </div>
          </div>
        )}
      </div>

      {!confirm && (
        <SaveBar disabled={!valid} label={isEdit ? 'บันทึกการแก้ไข' : 'บันทึก'}
          onDelete={isEdit ? () => { onDelete(kind, editItem.id); onClose(); } : null}
          onSave={() => {
            if (kind === 'task') { onSaveTask(form); onClose(); }
            else if (kind === 'event') doSaveEvent(false);
            else if (kind === 'sub') { onSaveSub(form); onClose(); }
            else { onSaveProject(form); onClose(); }
          }} />
      )}
    </window.Sheet>
  );
}

Object.assign(window, { AddSheet });
