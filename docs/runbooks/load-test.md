# Load test + cost per log (M33)

Two questions before launch: **how many people can one API box serve**, and **what does one log cost in Groq fees**.

## 1. Cost per log (real numbers, from real use)

Every Groq call the API makes is metered in `groq_calls` by `GroqUsageRecorder` (a listener on Laravel's HTTP
client; `GroqClient` is untouched). A row holds kind (speech/parse), model, status, tokens, estimated audio
seconds and latency. **No user id, no transcript, no content.** Retries and failures are rows too (we pay for them).

```bash
cd apps/api && php artisan costs:report --days=30
```

Also on `/admin/metrics` ("Groq cost (30 days)"). Repeat-meal logs (`origin: repeat`) never call Groq and are not
counted. `voicelog:eval` runs are tagged `console` and shown separately, never in cost per log.

**Prices are NOT verified.** Defaults in `config/costs.php` are placeholders. Before quoting a number, check
groq.com/pricing for the models in `config/groq.php` and set in `.env`:

```
GROQ_PRICE_STT_PER_HOUR=     # speech-to-text, $ per audio hour (Groq bills min 10 s per call)
GROQ_PRICE_PARSE_IN_PER_M=   # $ per 1M input tokens
GROQ_PRICE_PARSE_OUT_PER_M=  # $ per 1M output tokens
GROQ_PRICES_AS_OF=2026-12-17
```

Audio length is estimated from file size (64 kbps AAC, what the app records), so speech cost is approximate.

## 2. Load test (Groq stubbed, never real Groq)

Real Groq would cost money and hit Groq's own rate limits, so the API talks to a local stub with Groq-like latency.

```bash
# MySQL
docker compose -f infra/docker-compose.yml up -d mysql
# Groq stub (latency in ms; set from real groq_calls.duration_ms once you have it)
GROQ_STUB_PARSE_MS=1200 GROQ_STUB_STT_MS=500 python3 infra/loadtest/groq_stub.py 8099
# API with N PHP workers, pointed at the stub
cd apps/api && PHP_CLI_SERVER_WORKERS=8 GROQ_BASE_URL=http://127.0.0.1:8099 GROQ_API_KEY=stub php artisan serve --port 8011
# Test accounts (user1..N@loadtest.invalid; refuses in production)
php artisan loadtest:users 160 --out=/tmp/lt.json
# Run (k6: https://github.com/grafana/k6/releases)
K6_NO_USAGE_REPORT=true k6 run -e USERS=/tmp/lt.json -e VUS=80 -e DURATION=90s infra/loadtest/voice-log.js
# Clean up
php artisan loadtest:users --delete
```

Each virtual user = one account doing what a person does: open Today, type a log, save it, open Week, wait ~8 s.
That stays under the per-user limit (10 logs/min), so load grows with people, not with one account hammering.

## 3. Results (local, 2026-12-17)

Container: 4 vCPU, MySQL 8.4 in Docker, `php artisan serve` with 8 workers, stub parse 1.2 s ±25 %. **Not production.**

| People (VUs) | Logs/s | Requests/s | Log p95 | Today/Week/Save p95 | Errors |
|---|---|---|---|---|---|
| 40 | 3.6 | 14 | 1.5 s | 44 / 38 / 58 ms | 0 % |
| 80 | 5.6 | 23 | 3.1 s | 1.8 / 2.0 / 1.8 s | 0 % |
| 160 | 6.2 | 25 | 6.7 s | 5.4 / 5.6 / 5.4 s | 0 % |

Cost from the same run (stub token counts are real prompt size ÷ 4, so close to real): **~1,200 tokens in, ~160 out
per parse → ~$0.0003 per typed log** at default prices. A spoken log adds one speech call (≥10 s billed, ~$0.0001).

## 4. What it means

- **The ceiling is Groq wait, not CPU or MySQL.** A log holds a PHP worker for the whole Groq call. Max logs/s ≈
  workers ÷ Groq latency (8 ÷ 1.2 s ≈ 6.7; measured 6.2). Past that, everything queues, including Today and Week.
- **Scale by workers.** Production should run PHP-FPM / Octane with enough workers (e.g. 32 workers ≈ 25 logs/s)
  or several boxes behind a load balancer. Reads alone are fast (p95 < 60 ms while unsaturated).
- **Sizing:** 5 logs/s ≈ 18,000 logs/hour. If 15 % of a day's logs land in the busiest hour and people log 4×/day,
  one 8-worker box carries ~30,000 daily users. Re-run with real `duration_ms` from `groq_calls` before relying on it.
- **Groq's own limits** (requests/tokens per minute on our plan) may bind before our servers. Check the Groq console.
- **Cost:** at ~4 logs/day, ≈ $0.04–0.05 per person per month at default prices. Verify prices first (section 1).
