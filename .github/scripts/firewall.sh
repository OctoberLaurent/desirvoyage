#!/usr/bin/env bash
set -euo pipefail

: "${CPANEL_API_TOKEN:?Missing CPANEL_API_TOKEN}" "${CPANEL_SERVER:?Missing CPANEL_SERVER}"
: "${CPANEL_USERNAME:?Missing CPANEL_USERNAME}" "${RUNNER_IP:?Missing runner IP}"

api() {
    local method=$1
    shift
    curl -fsS --max-time 30 -H "Authorization: cpanel $CPANEL_USERNAME:$CPANEL_API_TOKEN" \
        --get "$@" "https://$CPANEL_SERVER:2083/execute/SshWhitelist/$method" |
        jq -e 'if .status == 1 then . else error("cPanel request failed") end'
}

# Remember any existing rules so cleanup only removes newly created access.
directions() {
    api list | jq -r --arg ip "$RUNNER_IP" '
      .data.list | if type == "array" then .[] else error("Unexpected firewall response") end | select(.address == $ip and (.port | tostring) == "22") | .direction'
}

before="$RUNNER_TEMP/ssh-before"
args=(--data-urlencode "address=$RUNNER_IP" --data-urlencode port=22)
case "$1" in
    open)
        existing=$(directions)
        printf '%s\n' "$existing" > "$before"
        if grep -qx in "$before"; then exit 0; fi
        api add "${args[@]}" >/dev/null
        for attempt in {1..6}; do
            if directions | grep -qx in; then exit 0; fi
            sleep 5
        done
        echo 'SSH access was not confirmed by cPanel.' >&2
        exit 1
        ;;
    close)
        if [[ ! -f "$before" ]] || grep -qx in "$before"; then exit 0; fi
        current=$(directions)
        failed=0
        for direction in in out; do
            if grep -qx "$direction" <<< "$current" && ! grep -qx "$direction" "$before"; then
                api remove "${args[@]}" --data-urlencode "direction=$direction" >/dev/null || failed=1
            fi
        done
        exit "$failed"
        ;;
    *) exit 2 ;;
esac
