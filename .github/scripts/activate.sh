#!/usr/bin/env bash
set -euo pipefail
revision=$1
stage=$2
cd "$HOME/desir-voyage.lepl.at"
export APP_ENV=prod APP_DEBUG=0 GIT_TERMINAL_PROMPT=0

test -s "$stage/entrypoints.json"
test -s "$stage/manifest.json"
test "$(git branch --show-current)" = master
git diff --quiet HEAD -- || { echo 'Tracked production files have local changes.' >&2; exit 1; }
git fetch --quiet origin master
if [[ $(git rev-parse FETCH_HEAD) != "$revision" ]]; then
    echo 'The tested commit is no longer the tip of master.' >&2
    exit 1
fi
git merge-base --is-ancestor HEAD "$revision"
if ! git diff --quiet HEAD "$revision" -- .env .htaccess public/.htaccess public/data; then
    echo 'This change requires manual review of production configuration or uploads.' >&2
    exit 1
fi
git merge --ff-only "$revision"
composer install --no-dev --prefer-dist --optimize-autoloader --no-interaction --no-progress --no-scripts
php bin/console assets:install public
# Keep old hashed assets available to clients with a cached page.
mkdir -p public/build
rsync -a --exclude=/entrypoints.json --exclude=/manifest.json "$stage/" public/build/
rsync -a "$stage/manifest.json" "$stage/entrypoints.json" public/build/
php bin/console cache:clear --env=prod --no-debug
