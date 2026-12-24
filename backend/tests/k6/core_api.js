// Uji beban K2 (PRD 8.3 Q-07): 50 pengguna simultan, 5 menit, 10.000 transaksi per usaha.
// Semua endpoint selain AI dan PDF. Jalankan:
//   k6 run -e BASE_URL=http://127.0.0.1:8000 -e USERS_FILE=../../perf/users.json tests/k6/core_api.js
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter, Trend } from 'k6/metrics';

const users = JSON.parse(open(__ENV.USERS_FILE || '../../perf/users.json'));
const BASE = __ENV.BASE_URL || 'http://127.0.0.1:8000';
const VUS = parseInt(__ENV.VUS || '50');
const DURATION = __ENV.DURATION || '5m';
const T0 = Date.now();
const server5xx = new Counter('server_5xx');
const unexpected = new Counter('unexpected_status');

export const options = {
  scenarios: {
    core: { executor: 'constant-vus', vus: VUS, duration: DURATION },
  },
  thresholds: {
    'http_req_duration': ['p(95)<1500'],
    'server_5xx': ['count==0'],
    'http_req_duration{endpoint:diagnosis}': ['p(95)<1500'],
    'http_req_duration{endpoint:profit_loss}': ['p(95)<1500'],
    'http_req_duration{endpoint:cash_flow}': ['p(95)<1500'],
    'http_req_duration{endpoint:balance_sheet}': ['p(95)<1500'],
    'http_req_duration{endpoint:trends}': ['p(95)<1500'],
    'http_req_duration{endpoint:problems}': ['p(95)<1500'],
    'http_req_duration{endpoint:gate}': ['p(95)<1500'],
    'http_req_duration{endpoint:action_cards}': ['p(95)<1500'],
    'http_req_duration{endpoint:anomalies}': ['p(95)<1500'],
    'http_req_duration{endpoint:growth_projection}': ['p(95)<1500'],
    'http_req_duration{endpoint:bank_pack}': ['p(95)<1500'],
    'http_req_duration{endpoint:transactions_list}': ['p(95)<1500'],
    'http_req_duration{endpoint:transaction_write}': ['p(95)<1500'],
    'unexpected_status': ['count==0'],
  },
  summaryTrendStats: ['avg', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

function isoDay(offset) {
  const d = new Date(Date.now() - offset * 86400000);
  return d.toISOString().slice(0, 10);
}
function uuid4() {
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    return (c === 'x' ? r : (r & 0x3) | 0x8).toString(16);
  });
}

export function setup() {
  const sessions = [];
  for (let i = 0; i < Math.min(VUS, users.length); i++) {
    const r = http.post(`${BASE}/api/v1/auth/login`, JSON.stringify({
      email: users[i].email, password: users[i].password }), { headers: { 'Content-Type': 'application/json' } });
    if (r.status !== 200) throw new Error(`login gagal untuk pengguna ${i}: ${r.status}`);
    sessions.push({ access: r.json('access_token'), refresh: r.json('refresh_token') });
  }
  return { sessions };
}

// Klien nyata menyegarkan token saat kedaluwarsa (TTL akses 5 sampai 15 menit); uji 5 menit
// harus melakukan hal yang sama agar tidak mengukur token basi.
let session = null;
function refreshSession() {
  const r = http.post(`${BASE}/api/v1/auth/refresh`, JSON.stringify({ refresh_token: session.refresh }),
    { headers: { 'Content-Type': 'application/json' }, tags: { endpoint: 'auth_refresh' } });
  if (r.status !== 200) { unexpected.add(1); console.error(`refresh gagal ${r.status}`); return; }
  session = { access: r.json('access_token'), refresh: r.json('refresh_token') };
}

function call(name, method, path, _unused, body) {
  const send = () => {
    const params = {
      headers: { Authorization: `Bearer ${session.access}`, 'Content-Type': 'application/json' },
      tags: { endpoint: name },
    };
    const url = `${BASE}/api/v1${path}`;
    return method === 'GET' ? http.get(url, params) : http.post(url, JSON.stringify(body), params);
  };
  let res = send();
  if (res.status === 401 && String(res.body).includes('TOKEN_EXPIRED')) {
    refreshSession();
    res = send();
  }
  if (res.status >= 500) server5xx.add(1);
  const ok = res.status >= 200 && res.status < 300;
  if (!ok) {
    unexpected.add(1);
    console.error(`STATUS t=${Math.round((Date.now() - T0) / 1000)}s ${res.status} ${name} ${String(res.body).slice(0, 160)}`);
  }
  check(res, { [`${name} 2xx`]: () => ok });
  return res;
}

const MIX = [
  [20, 'diagnosis', (t) => call('diagnosis', 'GET', '/diagnosis', t)],
  [14, 'profit_loss', (t) => call('profit_loss', 'GET', `/reports/profit-loss?from=${isoDay(29)}&to=${isoDay(0)}`, t)],
  [10, 'cash_flow', (t) => call('cash_flow', 'GET', `/reports/cash-flow?from=${isoDay(29)}&to=${isoDay(0)}`, t)],
  [5, 'balance_sheet', (t) => call('balance_sheet', 'GET', '/reports/balance-sheet', t)],
  [8, 'trends', (t) => call('trends', 'GET', '/reports/trends?range=3m', t)],
  [9, 'problems', (t) => call('problems', 'GET', '/problems', t)],
  [5, 'gate', (t) => call('gate', 'GET', '/diagnosis/gate', t)],
  [3, 'action_cards', (t) => call('action_cards', 'GET', '/action-cards', t)],
  [3, 'anomalies', (t) => call('anomalies', 'GET', '/anomalies', t)],
  [3, 'growth_projection', (t) => call('growth_projection', 'POST', '/growth/projection', t,
    { goal: 'tambah_alat', investasi_min: 10000000, investasi_maks: 20000000 })],
  [2, 'bank_pack', (t) => call('bank_pack', 'GET', `/reports/bank-pack?from=${isoDay(89)}&to=${isoDay(0)}`, t)],
  [3, 'transactions_list', (t) => call('transactions_list', 'GET', '/transactions?limit=50', t)],
  [16, 'transaction_write', (t) => call('transaction_write', 'POST', '/transactions', t, {
    client_uuid: uuid4(), type: 'sale', amount: 50000, occurred_on: isoDay(0), tag: 'usaha' })],
];
const TOTAL = MIX.reduce((s, m) => s + m[0], 0);

export default function (data) {
  if (session === null) session = data.sessions[(__VU - 1) % data.sessions.length];
  const token = null;
  let pick = Math.random() * TOTAL;
  for (const [w, , fn] of MIX) {
    pick -= w;
    if (pick <= 0) { fn(token); break; }
  }
  sleep(0.5 + Math.random());
}
