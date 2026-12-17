// k6 load test for the logging loop (M33). Runbook: docs/runbooks/load-test.md
//
//   k6 run -e BASE=http://127.0.0.1:8011/api/v1 -e USERS=apps/api/storage/app/loadtest-users.json \
//          -e VUS=50 -e DURATION=3m infra/loadtest/voice-log.js
//
// Each virtual user is one test account and does what a person does: open Today, type a log, save
// it, look at the week. It waits about 8 s between logs to stay under the 10 logs/min per-user limit,
// so load scales with VUS (accounts), like real users.
import http from 'k6/http';
import { check, sleep } from 'k6';
import { SharedArray } from 'k6/data';
import { Trend } from 'k6/metrics';

const BASE = __ENV.BASE || 'http://127.0.0.1:8011/api/v1';
const tokens = new SharedArray('tokens', () => JSON.parse(open(__ENV.USERS)).tokens);

const today = new Trend('t_dashboard', true);
const parse = new Trend('t_log_parse', true);
const confirm = new Trend('t_log_confirm', true);
const week = new Trend('t_week', true);

export const options = {
  scenarios: {
    people: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '30s', target: Number(__ENV.VUS || 20) },
        { duration: __ENV.DURATION || '2m', target: Number(__ENV.VUS || 20) },
        { duration: '15s', target: 0 },
      ],
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    t_dashboard: ['p(95)<800'],
    t_week: ['p(95)<800'],
    t_log_confirm: ['p(95)<800'],
    // Parse time is mostly Groq's: compare with the stub's latency, not an absolute.
  },
};

export default function () {
  const token = tokens[(__VU - 1) % tokens.length];
  const h = { headers: { Authorization: `Bearer ${token}`, Accept: 'application/json', 'Content-Type': 'application/json' } };

  const d = http.get(`${BASE}/dashboard/today`, h);
  today.add(d.timings.duration);
  check(d, { 'today 200': (r) => r.status === 200 });

  const p = http.post(`${BASE}/voice-logs`, JSON.stringify({ text: 'two roti, dal and curd for lunch', timezone: 'Asia/Kolkata' }), h);
  parse.add(p.timings.duration);
  if (check(p, { 'log 200': (r) => r.status === 200 })) {
    const log = p.json('data');
    const c = http.post(`${BASE}/voice-logs/${log.id}/confirm`, JSON.stringify({ draft: log.draft }), h);
    confirm.add(c.timings.duration);
    check(c, { 'confirm 201': (r) => r.status === 201 });
  }

  const w = http.get(`${BASE}/weeks/${new Date().toISOString().slice(0, 10)}`, h);
  week.add(w.timings.duration);
  check(w, { 'week 200': (r) => r.status === 200 });

  sleep(6 + Math.random() * 4); // a person, not a robot: ~8 s between logs
}
