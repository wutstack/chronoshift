// data.jsx — state seed, color maps, date/time helpers (Thai)
// Everything exported to window for cross-script use.

// ── Color palettes (premium pastel) ────────────────────────────
const PROJECT_COLORS = [
  { id: 'green',   name: 'เขียว',      hex: '#34A878', soft: '#E6F4EC' },
  { id: 'purple',  name: 'ม่วง',       hex: '#8E7BE8', soft: '#ECE8FB' },
  { id: 'orange',  name: 'ส้ม',        hex: '#EE8A57', soft: '#FBEBDF' },
  { id: 'emerald', name: 'เขียวมรกต',  hex: '#2BB0A4', soft: '#DFF3F1' },
  { id: 'pink',    name: 'ชมพู',       hex: '#E883A8', soft: '#FBE8F0' },
  { id: 'amber',   name: 'อำพัน',      hex: '#DDA63C', soft: '#F7EFD8' },
];
const INBOX_COLOR = { hex: '#9C9A92', soft: '#EFEDE8' };

// Mode accents — refined, premium
const SPACE = { hex: '#2A9D6F', soft: '#E6F4EC', deep: '#1E7A54' };
const TIME  = { hex: '#4574E0', soft: '#E9EFFC', deep: '#2F57BC' };

// Status palette for date chips
const STATUS = {
  active:  { label: 'กำลังทำ',   fg: '#2F57BC', bg: '#E9EFFC' },
  overdue: { label: 'เลยกำหนด',  fg: '#CE4636', bg: '#FBE9E6' },
  future:  { label: 'อนาคต',     fg: '#A9791C', bg: '#F7EFD8' },
  none:    { label: 'ไม่มีวันที่', fg: '#8A8780', bg: '#F0EEE9' },
};

// Neutral surface + radii + shadow tokens (warm) — light & dark themes
const RADII = { rCard: 18, rBtn: 14, rChip: 999, rSheet: 30, rInput: 13 };
const LIGHT = {
  dark: false,
  bg: '#F5F4F0', surface: '#FFFFFF', inset: '#F4F2ED', sunk: '#EFEDE7',
  line: '#EBE8E1', lineSoft: '#F1EFE9',
  ink: '#23211C', ink2: '#86837B', ink3: '#B3AFA5',
  solid: '#23211C', solidFg: '#FFFFFF',
  shCard: '0 1px 2px rgba(40,34,22,0.04), 0 2px 6px rgba(40,34,22,0.03)',
  shRaise: '0 8px 24px rgba(40,34,22,0.12)',
};
const DARK = {
  dark: true,
  bg: '#171512', surface: '#221F1A', inset: '#2A2620', sunk: '#34302A',
  line: '#363229', lineSoft: '#2A2620',
  ink: '#F2EFE8', ink2: '#A29D93', ink3: '#6C685F',
  solid: '#EFEDE6', solidFg: '#1A1815',
  shCard: '0 1px 2px rgba(0,0,0,0.4)',
  shRaise: '0 -8px 30px rgba(0,0,0,0.5)',
};
const T = { ...RADII, ...LIGHT };
function applyTheme(name) { Object.assign(T, name === 'dark' ? DARK : LIGHT); }

function colorOf(colorId) {
  if (typeof colorId === 'string' && colorId.charAt(0) === '#') return { hex: colorId, soft: colorId + '22', name: 'กำหนดเอง' };
  return PROJECT_COLORS.find(c => c.id === colorId) || INBOX_COLOR;
}

// ── Date helpers (ISO 'YYYY-MM-DD') ────────────────────────────
const TH_MONTH = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.'];
const TH_DOW = ['อา.','จ.','อ.','พ.','พฤ.','ศ.','ส.'];

function startOfToday() {
  const d = new Date();
  d.setHours(0, 0, 0, 0);
  return d;
}
function toISO(d) {
  const y = d.getFullYear(), m = String(d.getMonth() + 1).padStart(2, '0'), day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}
function parseISO(s) {
  if (!s) return null;
  const [y, m, d] = s.split('-').map(Number);
  return new Date(y, m - 1, d);
}
function addDays(iso, n) {
  const d = parseISO(iso) || startOfToday();
  d.setDate(d.getDate() + n);
  return toISO(d);
}
function offsetISO(n) { return toISO(addDaysDate(startOfToday(), n)); }
function addDaysDate(d, n) { const x = new Date(d); x.setDate(x.getDate() + n); return x; }
function diffDays(aISO, bISO) {
  const a = parseISO(aISO), b = parseISO(bISO);
  return Math.round((a - b) / 86400000);
}
const TODAY = toISO(startOfToday());

// Format a single date: "9 มิ.ย."
function fmtDay(iso) {
  const d = parseISO(iso);
  return `${d.getDate()} ${TH_MONTH[d.getMonth()]}`;
}
// Format a range compactly: "9–14 มิ.ย." / "30 พ.ค. – 4 มิ.ย." / "9 มิ.ย."
function fmtRange(start, end) {
  if (!start && !end) return null;
  if (start && !end) return fmtDay(start);
  if (!start && end) return fmtDay(end);
  const a = parseISO(start), b = parseISO(end);
  if (start === end) return fmtDay(start);
  if (a.getMonth() === b.getMonth()) {
    return `${a.getDate()}–${b.getDate()} ${TH_MONTH[b.getMonth()]}`;
  }
  return `${a.getDate()} ${TH_MONTH[a.getMonth()]} – ${b.getDate()} ${TH_MONTH[b.getMonth()]}`;
}

// Status of a task by its date range relative to today
function dateStatus(start, end) {
  if (!start && !end) return 'none';
  const s = start || end, e = end || start;
  if (diffDays(e, TODAY) < 0) return 'overdue';
  if (diffDays(s, TODAY) > 0) return 'future';
  return 'active';
}

// ── Time helpers ('HH:MM') ─────────────────────────────────────
function toMin(t) { const [h, m] = t.split(':').map(Number); return h * 60 + m; }
function fromMin(m) {
  m = ((m % 1440) + 1440) % 1440;
  return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
}

// Busy interval of an event in minutes [from, to] — onsite includes travel buffer
function busyInterval(ev) {
  const s = toMin(ev.start), e = toMin(ev.end);
  const from = ev.type === 'onsite' ? s - (ev.travel || 30) : s;
  return [from, e];
}
function overlaps(a, b) { return a[0] < b[1] && b[0] < a[1]; }

// Annotate each event on a given date with conflict info
function withConflicts(events) {
  return events.map((ev, i) => {
    let conflictWith = null;
    const ai = busyInterval(ev);
    for (let j = 0; j < events.length; j++) {
      if (j === i) continue;
      if (events[j].date !== ev.date) continue;
      if (overlaps(ai, busyInterval(events[j]))) { conflictWith = events[j].title; break; }
    }
    return { ...ev, conflictWith };
  });
}

// ── Seed state ─────────────────────────────────────────────────
let _uid = 100;
function uid(p) { return `${p}${++_uid}`; }

const SEED_PROJECTS = [
  { id: 'p1', name: 'รีแบรนด์เว็บไซต์',  color: 'purple',  start: offsetISO(-10), end: offsetISO(12) },
  { id: 'p2', name: 'แอปมือถือ Q3',      color: 'green',   start: offsetISO(-3),  end: offsetISO(24) },
  { id: 'p3', name: 'งานบ้าน & ครอบครัว', color: 'amber',  start: offsetISO(-2),  end: offsetISO(6)  },
  { id: 'p4', name: 'สุขภาพ',            color: 'pink',    start: offsetISO(-30), end: offsetISO(60) },
];

const SEED_TASKS = [
  // Inbox
  { id: 't1',  project: 'inbox', name: 'จองตั๋วเครื่องบินไปเชียงใหม่', done: false, start: null,         end: null },
  { id: 't2',  project: 'inbox', name: 'ตอบอีเมลฝ่ายบัญชี',           done: false, start: offsetISO(-1), end: offsetISO(0) },
  // p1 รีแบรนด์เว็บไซต์
  { id: 't3',  project: 'p1', name: 'ร่างโครงเว็บใหม่',   done: true,  start: offsetISO(-10), end: offsetISO(-4) },
  { id: 't4',  project: 'p1', name: 'ออกแบบหน้าแรก',      done: false, start: offsetISO(-3),  end: offsetISO(2), detail: 'ทำ hero section + เมนูนำทาง ตาม style guide ใหม่', note: 'รอไฟล์โลโก้เวอร์ชันใหม่จากทีมแบรนด์ก่อน' },
  { id: 't5',  project: 'p1', name: 'รีวิวกับทีม',        done: false, start: offsetISO(3),   end: offsetISO(4)  },
  { id: 't6',  project: 'p1', name: 'ส่งงานลูกค้า',       done: false, start: offsetISO(8),   end: offsetISO(12) },
  // p2 แอปมือถือ
  { id: 't7',  project: 'p2', name: 'เก็บ requirement',   done: true,  start: offsetISO(-3),  end: offsetISO(-1) },
  { id: 't8',  project: 'p2', name: 'ทำ prototype',       done: false, start: offsetISO(0),   end: offsetISO(6), detail: 'โฟลว์ล็อกอิน + onboarding 3 หน้า', note: '' },
  { id: 't9',  project: 'p2', name: 'เทสกับผู้ใช้',       done: false, start: offsetISO(7),   end: offsetISO(10) },
  { id: 't10', project: 'p2', name: 'ปล่อยเวอร์ชันเบต้า', done: false, start: offsetISO(18),  end: offsetISO(24) },
  // p3 งานบ้าน
  { id: 't11', project: 'p3', name: 'ซ่อมก๊อกน้ำ',        done: false, start: offsetISO(-2),  end: offsetISO(-1) },
  { id: 't12', project: 'p3', name: 'ซื้อของเข้าบ้าน',    done: false, start: offsetISO(0),   end: offsetISO(0)  },
  { id: 't13', project: 'p3', name: 'นัดช่างแอร์',         done: false, start: offsetISO(4),   end: offsetISO(5)  },
  // p4 สุขภาพ
  { id: 't14', project: 'p4', name: 'ตรวจสุขภาพประจำปี',  done: false, start: offsetISO(14),  end: offsetISO(14) },
  { id: 't15', project: 'p4', name: 'วิ่ง 5 กม. ทุกสัปดาห์', done: false, start: offsetISO(-30), end: offsetISO(60) },
];

const SEED_EVENTS = [
  { id: 'e1', title: 'สแตนด์อัพทีม',     project: 'p2', date: offsetISO(0), start: '09:30', end: '10:00', type: 'online', link: 'https://meet.example.com/standup', travel: 30 },
  { id: 'e2', title: 'พบลูกค้า รีแบรนด์', project: 'p1', date: offsetISO(0), start: '14:00', end: '15:00', type: 'onsite', link: '', travel: 30 },
  { id: 'e3', title: 'รีวิวดีไซน์',       project: 'p1', date: offsetISO(0), start: '14:45', end: '15:30', type: 'online', link: 'https://meet.example.com/review', travel: 30 },
  { id: 'e4', title: 'คุยสเปกแอป',        project: 'p2', date: offsetISO(1), start: '11:00', end: '11:45', type: 'online', link: 'https://meet.example.com/spec', travel: 30 },
  { id: 'e5', title: 'ออกกำลังกาย',       project: 'p4', date: offsetISO(2), start: '18:00', end: '19:00', type: 'onsite', link: '', travel: 30 },
];

// ── Subscriptions ──────────────────────────────────────────────
const SUB = { hex: '#7B61E0', soft: '#EDEAFC', deep: '#4F3DBB' };
const SUB_CATEGORIES = [
  { id: 'entertain', name: 'บันเทิง',        hex: '#E883A8', soft: '#FBE8F0' },
  { id: 'music',     name: 'เพลง',           hex: '#34A878', soft: '#E6F4EC' },
  { id: 'work',      name: 'ทำงาน',          hex: '#4574E0', soft: '#E9EFFC' },
  { id: 'cloud',     name: 'คลาวด์/จัดเก็บ', hex: '#2BB0A4', soft: '#DFF3F1' },
  { id: 'fitness',   name: 'สุขภาพ/ฟิตเนส',  hex: '#EE8A57', soft: '#FBEBDF' },
  { id: 'learn',     name: 'เรียนรู้',        hex: '#8E7BE8', soft: '#ECE8FB' },
  { id: 'other',     name: 'อื่น ๆ',          hex: '#9C9A92', soft: '#EFEDE8' },
];
function catOf(id) { return SUB_CATEGORIES.find(c => c.id === id) || SUB_CATEGORIES[SUB_CATEGORIES.length - 1]; }

const CYCLE = {
  daily:   { label: 'รายวัน',  per: '/วัน',    perMonth: 30 },
  monthly: { label: 'รายเดือน', per: '/เดือน', perMonth: 1 },
  yearly:  { label: 'รายปี',   per: '/ปี',     perMonth: 1 / 12 },
};
function monthlyCost(s) { return s.price * CYCLE[s.cycle].perMonth; }
function fmtMoney(n, cur) {
  return (cur || '฿') + Math.round(n).toLocaleString('en-US');
}
function daysRemaining(s) { return window.diffDays(s.nextBilling, TODAY); }

const SEED_SUBS = [
  { id: 's1', name: 'สตรีมมิ่งหนัง',     category: 'entertain', cycle: 'monthly', price: 419,  currency: '฿', nextBilling: offsetISO(3),   payment: 'บัตรเครดิต ••4242', account: 'me@email.com',   autoRenew: true,  note: 'แชร์กับน้อง จ่ายคนละครึ่ง', status: 'active' },
  { id: 's2', name: 'ฟังเพลง Premium',   category: 'music',     cycle: 'monthly', price: 159,  currency: '฿', nextBilling: offsetISO(1),   payment: 'PromptPay',         account: '081-234-5678',   autoRenew: true,  note: '', status: 'active' },
  { id: 's3', name: 'คลาวด์ 200GB',      category: 'cloud',     cycle: 'monthly', price: 99,   currency: '฿', nextBilling: offsetISO(12),  payment: 'บัตรเดบิต ••8801',  account: 'me@email.com',   autoRenew: true,  note: '', status: 'active' },
  { id: 's4', name: 'AI ผู้ช่วยเขียนงาน', category: 'work',      cycle: 'monthly', price: 720,  currency: '฿', nextBilling: offsetISO(20),  payment: 'บัตรเครดิต ••4242', account: 'work@email.com', autoRenew: true,  note: 'เบิกบริษัทได้', status: 'active' },
  { id: 's5', name: 'ยิม Fitness',       category: 'fitness',   cycle: 'yearly',  price: 7900, currency: '฿', nextBilling: offsetISO(180), payment: 'บัตรเครดิต ••4242', account: '-',              autoRenew: false, note: 'พิจารณาต่อปีหน้า', status: 'active' },
  { id: 's7', name: 'ที่จอดรถออฟฟิศ',     category: 'other',     cycle: 'daily',   price: 40,   currency: '฿', nextBilling: offsetISO(1),   payment: 'True Wallet',       account: '-',              autoRenew: true,  note: 'คิดเฉพาะวันทำงาน', status: 'active' },
  { id: 's6', name: 'นิตยสารข่าว',       category: 'learn',     cycle: 'monthly', price: 120,  currency: '฿', nextBilling: offsetISO(-5),  payment: 'บัตรเครดิต ••4242', account: 'me@email.com',   autoRenew: false, note: 'ยกเลิกเพราะไม่ค่อยได้อ่าน', status: 'cancelled' },
];

Object.assign(window, {
  PROJECT_COLORS, INBOX_COLOR, SPACE, TIME, STATUS, T, applyTheme, colorOf,
  SUB, SUB_CATEGORIES, catOf, CYCLE, monthlyCost, fmtMoney, daysRemaining, SEED_SUBS,
  TH_MONTH, TH_DOW, TODAY, toISO, parseISO, addDays, offsetISO, diffDays,
  fmtDay, fmtRange, dateStatus, toMin, fromMin, busyInterval, overlaps, withConflicts,
  uid, SEED_PROJECTS, SEED_TASKS, SEED_EVENTS, startOfToday,
});
