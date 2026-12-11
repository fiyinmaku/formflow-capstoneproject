#!/usr/bin/env bash
# FormFlow live demo helper.
# Usage: ./scripts/demo.sh [all|status|ports|submit|pipeline|history|data|rollback [TAG]|forward [TAG]]
set -u
cd "$(dirname "$0")/.." || exit 1

VM_IP="${VM_IP:-20.169.169.7}"
VM_USER="${VM_USER:-azureuser}"
KEY="${SSH_KEY:-$HOME/.ssh/formflow_deploy}"
STATE="$HOME/.formflow_demo_last"
SSH="ssh -i $KEY -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new $VM_USER@$VM_IP"

hdr()   { printf '\n\033[1;36m== %s ==\033[0m\n' "$1"; }
pause() { [ "${NOPAUSE:-}" = 1 ] || read -r -p "Press Enter to continue... " _; }
live()  { curl -fs -m 10 "http://$VM_IP/api/version" | sed -n 's/.*"version":"\([^"]*\)".*/\1/p'; }

status() {
  hdr "What is live right now"
  echo "Version: $(curl -fs -m 10 "http://$VM_IP/api/version")"
  echo "Health:  $(curl -fs -m 10 "http://$VM_IP/api/health")"
  $SSH "docker ps --format '{{.Names}}  {{.Image}}'"
}

ports() {
  hdr "Only port 80 is reachable from outside"
  for p in 3000 5432; do
    if curl -s -m 5 "http://$VM_IP:$p" >/dev/null 2>&1; then echo "port $p OPEN (bad)"; else echo "port $p not reachable (correct)"; fi
  done
}

submit() {
  hdr "Save a form entry"
  curl -s -X POST "http://$VM_IP/api/submissions" -H "Content-Type: application/json" \
    -d '{"name":"Demo User","email":"demo@example.com","message":"Live demo entry"}'
  echo
}

data() {
  hdr "Saved entries (data check)"
  curl -s "http://$VM_IP/api/submissions"
  echo
}

history() {
  hdr "Deploy history"
  $SSH "cat /opt/formflow/deploy-history.log"
}

pipeline() {
  hdr "Push a change and let the pipeline deploy it"
  cur=$(grep -o 'FormFlow v[0-9]*' frontend/index.html | head -n 1 | grep -o '[0-9]*$')
  [ -n "$cur" ] || { echo "No 'FormFlow vN' footer found in frontend/index.html"; return 1; }
  next=$((cur + 1))
  sed -i "s/FormFlow v$cur/FormFlow v$next/" frontend/index.html
  git add frontend/index.html && git commit -q -m "demo: footer v$next" && git push -q origin main || return 1
  sha=$(git rev-parse --short=7 HEAD)
  echo "Pushed commit $sha. Open the Actions tab on GitHub. Waiting for it to go live..."
  for i in $(seq 1 40); do
    v=$(live)
    if [ "$v" = "$sha" ]; then echo; echo "LIVE: $v"; return 0; fi
    printf '.'; sleep 6
  done
  echo; echo "Not live after 4 minutes. Check the Actions tab."
}

rollback() {
  cur=$(live); echo "$cur" > "$STATE"
  tag="${1:-}"
  if [ -z "$tag" ]; then
    mapfile -t tags < <($SSH "awk '{print \$2}' /opt/formflow/deploy-history.log" | tac | awk '!seen[$0]++' | grep -v "^$cur\$")
    [ "${#tags[@]}" -gt 0 ] || { echo "No earlier version found. Use: demo.sh rollback TAG"; return 1; }
    hdr "Versions you can roll back to (live now: $cur)"
    for i in "${!tags[@]}"; do printf '  %d) %s\n' $((i+1)) "${tags[$i]}"; done
    if [ "${NOPAUSE:-}" = 1 ]; then choice=1; else read -r -p "Pick a number or type a tag [1]: " choice; fi
    choice="${choice:-1}"
    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#tags[@]}" ]; then
      tag="${tags[$((choice-1))]}"
    else
      tag="$choice"
    fi
  fi
  [[ "$tag" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Invalid tag: $tag"; return 1; }
  hdr "Roll back $cur -> $tag"
  time $SSH "/opt/formflow/rollback.sh $tag manual-rollback"
  echo "Live now: $(live)"
}

new_version() {
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  cur=$(live)
  hdr "Create a NEW version (commit + push, pipeline builds and deploys)"
  echo "demo build $(date -u +%FT%TZ)" >> "$root/frontend/.build-trigger"
  git -C "$root" add frontend/.build-trigger
  git -C "$root" commit -q -m "demo: new build $(date +%H%M%S)"
  git -C "$root" push -q
  echo "Pushed. Waiting for the pipeline (up to 6 min)..."
  for i in $(seq 1 72); do
    now=$(live)
    [ -n "$now" ] && [ "$now" != "$cur" ] && break
    sleep 5
  done
  echo "Live now: $(live)"
}

forward() {
  cur=$(live)
  tag="${1:-}"
  if [ -z "$tag" ]; then
    prev=$(cat "$STATE" 2>/dev/null)
    mapfile -t tags < <($SSH "awk '{print \$2}' /opt/formflow/deploy-history.log" | tac | awk '!seen[$0]++' | grep -v "^$cur\$")
    hdr "Roll forward options (live now: $cur)"
    for i in "${!tags[@]}"; do
      mark=""; [ "${tags[$i]}" = "$prev" ] && mark="  <- live before rollback"
      printf '  %d) %s%s\n' $((i+1)) "${tags[$i]}" "$mark"
    done
    echo "  n) Build a NEW version (use if the older ones are faulty)"
    if [ "${NOPAUSE:-}" = 1 ]; then choice=""; else read -r -p "Pick a number, type a tag, or n [${prev:-1}]: " choice; fi
    if [ "$choice" = "n" ] || [ "$choice" = "N" ]; then new_version; return; fi
    if [ -z "$choice" ]; then
      tag="${prev:-${tags[0]}}"
    elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#tags[@]}" ]; then
      tag="${tags[$((choice-1))]}"
    else
      tag="$choice"
    fi
  fi
  [[ "$tag" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Invalid tag: $tag"; return 1; }
  hdr "Roll forward $cur -> $tag"
  time $SSH "/opt/formflow/rollback.sh $tag manual-roll-forward"
  echo "Live now: $(live)"
}

all() {
  status; pause; ports; pause; submit; data; pause
  pipeline; pause; history; pause
  rollback; pause; data; pause; forward; history
}

case "${1:-all}" in
  all) all ;;
  status) status ;;
  ports) ports ;;
  submit) submit ;;
  data) data ;;
  history) history ;;
  pipeline) pipeline ;;
  rollback) shift; rollback "${1:-}" ;;
  forward) shift; forward "${1:-}" ;;
  *) echo "Usage: $0 [all|status|ports|submit|pipeline|history|data|rollback [TAG]|forward [TAG]]" ;;
esac
