# Parse prompt tokens (M35)

Each log sends Groq: a system prompt, the user's sentence + reminders, and the JSON schema (strict mode).
M35 cut that from about 1,330 to about 1,015 input tokens (estimate: characters ÷ 4, same request built both ways):

| Part | Before | After |
|---|---|---|
| System prompt | 2,005 chars | 1,649 (schema descriptions folded in, rules said once) |
| User message (4 reminders) | 534 | 405 (days as `daily` / `weekdays` / `mon,wed`) |
| Schema | 2,454 | 1,735 (sent without `description`s; contract file unchanged) |

The rest is the schema's shape, which is the contract (`packages/contracts/voice-log.schema.json`): changing it needs the CEO's OK.

## Check accuracy and real tokens (needs the real Groq key; this is the only Groq-calling command)

Run on `main` (before) and on the M35 branch (after), same machine:

```bash
cd apps/api
php artisan voicelog:eval            # must stay >= 90 % (exit code 0)
php artisan costs:report --days=1    # "Eval tokens per parse: in / out" = real Groq counts
```

## Output tokens: reasoning effort

The parse model (`openai/gpt-oss-120b`) reasons before answering, and those hidden tokens are billed as output.
To try less reasoning:

```bash
GROQ_REASONING_EFFORT=low php artisan voicelog:eval && php artisan costs:report --days=1
```

Keep it in `.env` only if the eval still passes. `medium` is the in-between. Unset = Groq's default.
