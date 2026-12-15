#!/usr/bin/env bash
# One-time setup: installs the LATEST Laravel into apps/api and creates the Flutter
# project in apps/mobile, keeping every file already in the repo.
#
#   ./infra/scripts/setup.sh "BoloFit" com.dneco
#
# Needs: PHP 8.3+, Composer, Flutter (stable), git.
set -euo pipefail

APP_NAME="${1:-HealthApp}"
ORG="${2:-com.dneco}"
SNAKE="$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/_/g')"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

echo "▶ App: $APP_NAME | package: $ORG.$SNAKE"

# ---------- API (Laravel) ----------
if [ ! -f apps/api/artisan ]; then
  command -v composer >/dev/null || { echo "✗ Composer not found"; exit 1; }
  TMP="$(mktemp -d)"
  echo "▶ Installing latest Laravel…"
  composer create-project laravel/laravel "$TMP/api" --prefer-dist --no-interaction

  # Drop files that must not land in our repo:
  #  - .env / database.sqlite: generated for the temp project (wrong APP_NAME, stale key)
  #  - .github, CHANGELOG.md, .styleci.yml: laravel/laravel's own repo files (export-ignore).
  #    They leak in when Composer falls back to git clones (e.g. behind a proxy).
  #  - CLAUDE.md / AGENTS.md: Laravel Boost agent notes; the repo-root CLAUDE.md is the source of truth.
  rm -rf "$TMP/api/.env" "$TMP/api/database/database.sqlite" "$TMP/api/.github" \
         "$TMP/api/CHANGELOG.md" "$TMP/api/.styleci.yml" "$TMP/api/CLAUDE.md" "$TMP/api/AGENTS.md"

  rm apps/api/.env.example
  cp -rn "$TMP/api/." apps/api/          # -n: never overwrite our files
  rm -rf "$TMP"

  # Keep Laravel's full .env.example, add our Groq block once.
  grep -q GROQ_API_KEY apps/api/.env.example || printf '\n# --- Groq (server side ONLY) ---\nGROQ_API_KEY=\nGROQ_STT_MODEL=whisper-large-v3-turbo\nGROQ_PARSE_MODEL=openai/gpt-oss-120b\n' >> apps/api/.env.example
  sed -i.bak "s/^APP_NAME=.*/APP_NAME=\"$APP_NAME\"/" apps/api/.env.example && rm -f apps/api/.env.example.bak

  cd apps/api
  cp -n .env.example .env
  php artisan key:generate
  # Sanctum. install:api refuses to run fully when routes/api.php exists (ours), so it
  # skips registering the api routes; we register them ourselves below.
  php artisan install:api --without-migration-prompt --no-interaction || true
  if ! grep -q "routes/api.php" bootstrap/app.php; then
    perl -pi -e "s#^(\s*)web: __DIR__.'/../routes/web.php',#\$&\n\$1api: __DIR__.'/../routes/api.php',#" bootstrap/app.php
  fi
  grep -q "routes/api.php" bootstrap/app.php || { echo "✗ could not register routes/api.php in bootstrap/app.php"; exit 1; }
  cd "$ROOT"
  echo "✓ $(cd apps/api && php artisan --version)"
else
  echo "• apps/api already installed — skipped"
fi

# ---------- Mobile (Flutter) ----------
if [ ! -f apps/mobile/pubspec.yaml ]; then
  if command -v flutter >/dev/null; then
    echo "▶ Creating Flutter project…"
    flutter create --org "$ORG" --project-name "$SNAKE" --platforms ios,android apps/mobile

    # Register asset folders in pubspec.yaml
    awk '
      { print }
      /^  uses-material-design: true/ && !done {
        print "  assets:"
        print "    - assets/images/"
        print "    - assets/icons/"
        print "    - assets/illustrations/"
        print "    - assets/animations/"
        print "    - assets/branding/"
        done=1
      }' apps/mobile/pubspec.yaml > apps/mobile/pubspec.tmp && mv apps/mobile/pubspec.tmp apps/mobile/pubspec.yaml

    (cd apps/mobile && flutter pub add health record flutter_local_notifications timezone firebase_messaging dio flutter_riverpod flutter_secure_storage go_router)
    echo "✓ Flutter project created"
  else
    echo "! Flutter not found — install it, then re-run this script for apps/mobile"
  fi
else
  echo "• apps/mobile already created — skipped"
fi

# ---------- Git ----------
if [ ! -d .git ]; then
  git init -q -b main && git add -A && git commit -qm "Initial $APP_NAME monorepo"
  echo "✓ git repo initialised"
fi

echo
echo "Next:"
echo "  1. docker compose -f infra/docker-compose.yml up -d     (MySQL + Redis)"
echo "  2. apps/api/.env → GROQ_API_KEY (DB_* already point at the MySQL container), then: cd apps/api && php artisan migrate --seed"
echo "  3. Add User relations (docs/runbooks/setup.md)"
