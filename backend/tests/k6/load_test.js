import http from "k6/http";
import { check, sleep } from "k6";

// Gate Rilis K2 (PRD 8.3 Q-07): 50 pengguna simultan, 5 menit, p95 < 1,5 detik, 0 error 5xx.
// Jalankan:
// k6 run -e BASE_URL=http://localhost:8000/api/v1 -e ACCESS_TOKEN=<jwt> tests/k6/load_test.js
export const options = {
  vus: 50,
  duration: "5m",
  thresholds: {
    http_req_duration: ["p(95)<1500"],
    http_req_failed: ["rate<0.001"],
  },
};

const BASE = __ENV.BASE_URL || "http://localhost:8000/api/v1";
const TOKEN = __ENV.ACCESS_TOKEN || "";

export default function () {
  const headers = {
    Authorization: `Bearer ${TOKEN}`,
    "Content-Type": "application/json",
  };

  const health = http.get(`${BASE}/health`);
  check(health, { "health 200": (r) => r.status === 200 });

  if (TOKEN) {
    const diag = http.get(`${BASE}/diagnosis`, { headers });
    check(diag, { "diagnosis < 500": (r) => r.status < 500 });

    const pl = http.get(`${BASE}/reports/profit-loss?from=2026-12-01&to=2026-12-31`, {
      headers,
    });
    check(pl, { "profit-loss < 500": (r) => r.status < 500 });

    const tx = http.get(`${BASE}/transactions?limit=20`, { headers });
    check(tx, { "transactions < 500": (r) => r.status < 500 });
  }

  sleep(1);
}
