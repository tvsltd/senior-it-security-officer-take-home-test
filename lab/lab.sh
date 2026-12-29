#!/usr/bin/env bash
# Tessaro Pay practice lab. Usage: bash lab.sh start | stop | reset | shell | get | status | handback | delete
cd "$(dirname "$0")" || exit 1
DC="docker compose -f compose.yaml"
need_docker() { docker info >/dev/null 2>&1 || { echo "Docker is not running. Start Docker Desktop (or your Docker app) and try again."; exit 1; }; }
STEP=""
SERVERS="secpc waz01 indexer dashboard gateway storage web01 db01 fs01 vpn01 dc01"
LOG="${TMPDIR:-/tmp}"; LOG="${LOG%/}/tessaro-lab.log"
say() { echo "[$(date +%H:%M:%S)] $*"; }
# run_step <progress function> <command...>: runs the command with its output in the log, and reports every 15 seconds until it ends.
run_step() {
  local progress=$1 began=$SECONDS pid code n=0 t; shift
  printf '\n===== %s: %s\n' "$(date '+%F %T')" "$*" >>"$LOG"
  "$@" >>"$LOG" 2>&1 </dev/null & pid=$!
  trap 'kill $pid 2>/dev/null; echo; echo "Stopped. Run the same command again to carry on."; exit 130' INT TERM
  while kill -0 $pid 2>/dev/null; do
    sleep 1; n=$((n + 1))
    [ $((n % 15)) -eq 0 ] && kill -0 $pid 2>/dev/null && { t=$((SECONDS - began)); say "  still working, $((t / 60))m $((t % 60))s so far. $($progress)"; }
  done
  wait $pid; code=$?; trap - INT TERM; t=$((SECONDS - began))
  [ $code -eq 0 ] && say "  done in $((t / 60))m $((t % 60))s"
  return $code
}
build_progress() {
  LC_ALL=C awk '
    function mb(s) { return s ~ /GB$/ ? s * 1000 : s ~ /MB$/ ? s + 0 : s ~ /kB$/ ? s / 1000 : s / 1000000 }
    /^=====/ { n = 0; split("", got); split("", size) }
    /^#[0-9]+ (DONE|CACHED)/ { n++ }
    $2 ~ /^sha256:/ && $4 == "/" { got[$2] = mb($3); size[$2] = mb($5) }
    END { for (k in size) { a += got[k]; b += size[k] }
      printf "Build steps finished: %d.", n; if (b >= 1) printf " Downloaded %d MB of %d MB found so far.", a, b; print "" }' "$LOG"
}
start_progress() {
  $DC ps -a --format '{{.Service}} {{.State}} {{.Health}}' 2>/dev/null | awk -v all="$SERVERS" '
    $3 == "healthy" || ($2 == "running" && $3 == "") { ok[$1] = 1 }
    END { n = split(all, s, " "); for (i = 1; i <= n; i++) if (s[i] in ok) r++; else w = w " " s[i]; printf "Ready: %d of %d.%s\n", r, n, (w ? " Waiting for:" w : "") }'
}
failed() { echo; echo "Last lines of the log:"; tail -20 "$LOG"; echo; echo "$1"; echo "Full log: $LOG"; exit 1; }
build() {
  # shellcheck disable=SC2046,SC2086
  docker image inspect $(printf 'tessaro/%s ' $SERVERS) >/dev/null 2>&1 && return
  local stop="The build stopped. Check your internet connection and run the same command again; it carries on where it stopped."
  echo "First start: downloading and building the lab. This happens once and can take 10 to 30 minutes."
  echo "You will see a progress line every 15 seconds. Some steps are large downloads, so the step count can stay the same for several minutes while the download count goes up."
  echo "Full log: $LOG"
  say "Step 1 of 4: building the base system"
  run_step build_progress docker build --progress=plain -t tessaro/base images/base || failed "$stop"
  say "Step 2 of 4: adding the Wazuh agent"
  run_step build_progress docker build --progress=plain -t tessaro/agent images/agent || failed "$stop"
  say "Step 3 of 4: downloading and building the 11 servers (the longest step)"
  run_step build_progress env BUILDKIT_PROGRESS=plain $DC build || failed "$stop"
  STEP="Step 4 of 4: "
}
up() {
  local m; m=$(docker info --format '{{.MemTotal}}' 2>/dev/null)
  [ "${m:-0}" -gt 0 ] && [ "$m" -lt 3700000000 ] && echo "Warning: Docker has less than 4 GB of memory. Give it at least 4 GB in its settings if the lab is slow or will not start."
  say "${STEP}starting the servers. This takes about 2 minutes."
  run_step start_progress $DC up -d --wait --no-build || { start_progress; failed "Something did not start. Run: bash lab.sh status"; }
  printf '\nThe lab is ready.\n  Wazuh dashboard:  https://localhost:8443\n  Customer portal:  http://localhost:8080\n  Your workstation: bash lab.sh shell\n'
}
case "$1" in
  start) need_docker; : >"$LOG"; build; up;;
  stop) need_docker; $DC stop; echo "Stopped. Your changes are kept.";;
  reset) need_docker; : >"$LOG"; echo "Putting every server back to its original state."; $DC down -v --remove-orphans; build; up;;
  shell) need_docker; exec docker exec -it -u secadmin -w /home/secadmin/work tessaro-secpc-1 bash -l;;
  get) need_docker; mkdir -p work && docker cp tessaro-secpc-1:/home/secadmin/work/. work/ && echo "Copied to $(pwd)/work";;
  status) need_docker; $DC ps -a --format 'table {{.Service}}\t{{.Status}}';;
  handback) need_docker; rm -rf handback; mkdir handback
    for h in dc01 vpn01 fs01 db01 web01 waz01 storage secpc; do
      echo "Saving $h"; docker exec "tessaro-$h-1" /usr/local/sbin/host-snapshot /var/tmp/snap.tar.zst && docker cp -q "tessaro-$h-1:/var/tmp/snap.tar.zst" "handback/$h.tar.zst" || { echo "Could not save $h. Is the lab running?"; exit 1; }
      docker exec "tessaro-$h-1" rm -f /var/tmp/snap.tar.zst
    done
    tar -cf handback.tar handback && rm -rf handback && echo "Send us this file: $(pwd)/handback.tar";;
  delete) need_docker; $DC down -v --rmi all --remove-orphans; docker image rm -f tessaro/base tessaro/agent 2>/dev/null; echo "The lab has been removed. You can delete this folder.";;
  *) echo "Usage: bash lab.sh start | stop | reset | shell | get | status | handback | delete";;
esac
