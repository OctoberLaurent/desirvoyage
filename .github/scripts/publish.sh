#!/usr/bin/env bash
set -euo pipefail

[[ "$CPANEL_USERNAME" =~ ^[a-zA-Z0-9_]+$ && "$CPANEL_SERVER" =~ ^[a-zA-Z0-9.-]+$ ]]
[[ "$GITHUB_SHA" =~ ^[a-f0-9]{40}$ ]]
target="$CPANEL_USERNAME@$CPANEL_SERVER"
ssh_cmd=(ssh -i "$HOME/.ssh/deploy_key" -o BatchMode=yes -o IdentitiesOnly=yes
         -o StrictHostKeyChecking=yes -o ConnectTimeout=15)
stage=$("${ssh_cmd[@]}" "$target" 'mktemp -d "$HOME/.desir-assets.XXXXXXXX"')
[[ "$stage" =~ ^/home/$CPANEL_USERNAME/\.desir-assets\.[[:alnum:]]{8}$ ]]
trap '"${ssh_cmd[@]}" "$target" "rm -rf -- $stage"' EXIT

rsync -az --chmod=D755,F644 --timeout=60 -e "${ssh_cmd[*]}" public/build/ "$target:$stage/"
"${ssh_cmd[@]}" "$target" "bash -s -- $GITHUB_SHA $stage" < .github/scripts/activate.sh
