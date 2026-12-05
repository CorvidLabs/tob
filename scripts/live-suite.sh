#!/usr/bin/env bash
# Live end-to-end suite for live-suite-1: one command drives the real tob
# binary through the full agent loop and stays safe on the real machine.
#
# Steps: cast -> send -> do-quest -> poll -> stop -> status -> ledger-verify.
# Each step prints "PASS <name>" or "FAIL <name>" with the captured output; the
# suite exits non-zero naming the first failing step.
#
# Run-tagged sessions: RUNID=$(date +%s) and RUNTAG=tob-live-$RUNID, so the
# sessions this run starts are named tob-live-<runid>-* (the spawn name `tob-<seat>`
# with seat `live-<runid>-<n>`).
#
# Temp root: TOB_QUESTS/TOB_PARTIES/TOB_CONFIG_HOME/TOB_LEDGER/TOB_SEATS all point
# inside a mktemp -d root, and a sentinel file is placed in the real paths' place
# when those directories exist; the exit cleanup asserts it stayed untouched.

set -euo pipefail

RUNID=$(date +%s)
RUNTAG=tob-live-$RUNID
LIVE_SEAT_LEAD="live-${RUNID}-lead"
LIVE_SEAT_ADVISOR_A="live-${RUNID}-advisor-a"
LIVE_SEAT_ADVISOR_B="live-${RUNID}-advisor-b"
LIVE_PARTY="$RUNTAG"
LIVE_SESSION_TAG_PREFIX="tob-live-${RUNID}-"
PARTY_SHAPE="advisors"
POLL_MESSAGE="live-suite-1: the advisor poll returns an honest verdict or an honest timeout"
POLL_DEADLINE=600

# REQ-core-42 (rune backend): the live suite drives the same smoke flow through
# the backend the run configuration names — the default is herdr; an explicit
# TOB_LIVE_BACKEND=rune drives a rune-backed seat through the same flow (the
# rune backend is the default when Herdr is absent).
LIVE_BACKEND="${TOB_LIVE_BACKEND:-herdr}"

TMPROOT=$(mktemp -d "${TMPDIR:-/tmp}/tob-live-suite.XXXXXXXX")

# The real (pre-override) paths this run must never touch; a sentinel file is
# placed there when the path exists and must survive the run untouched.
REAL_QUESTS="${HOME}/.tob/quests"
REAL_PARTIES="${HOME}/parties"
REAL_LEDGER="${HOME}/.local/share/tob/ledger"
REAL_CONFIG_HOME="${HOME}/.config/tob"
SENTINEL_NAME="tob-live-suite-sentinel"
SENTINEL_CONTENT="tob-live-suite-sentinel"

export TOB_QUESTS="${TMPROOT}/quests"
export TOB_PARTIES="${TMPROOT}/parties"
export TOB_CONFIG_HOME="${TMPROOT}/config"
export TOB_LEDGER="${TMPROOT}/ledger"
export TOB_SEATS="${TMPROOT}/config/tob.toml"

mkdir -p "${TOB_QUESTS}" "${TOB_PARTIES}" "${TOB_CONFIG_HOME}" "${TOB_LEDGER}"

cat > "${TOB_SEATS}" <<EOF
# All three seats use the tob-live-smoke template (one-line answers, no repo
# exploration): the worker/reviewer templates turn any probe into a full work
# order — flint implemented an unsolicited evidence-ledger fix instead of
# replying, and qwen38 re-reviewed the repo past a 1200 s deadline. The suite
# drives the HARNESS loop, not model diligence; deep templates stay for real
# work. Model is the fast local Qwen (70 tok/s class).
[seats.${LIVE_SEAT_LEAD}]
template = "tob-live-smoke"
harness = "${LIVE_BACKEND}"
model = "omlx/Qwen3.8-27B-oQ6e-mtp"
role = "lead"

[seats.${LIVE_SEAT_ADVISOR_A}]
template = "tob-live-smoke"
harness = "${LIVE_BACKEND}"
model = "omlx/Qwen3.8-27B-oQ6e-mtp"
role = "advisor"

[seats.${LIVE_SEAT_ADVISOR_B}]
template = "tob-live-smoke"
harness = "${LIVE_BACKEND}"
model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
role = "advisor"
EOF

place_sentinels() {
  local d
  for d in "${REAL_QUESTS}" "${REAL_PARTIES}" "${REAL_LEDGER}" "${REAL_CONFIG_HOME}"; do
    if [ -d "$d" ]; then
      printf '%s\n' "$SENTINEL_CONTENT" > "${d}/${SENTINEL_NAME}"
    fi
  done
}

check_sentinels() {
  local d
  for d in "${REAL_QUESTS}" "${REAL_PARTIES}" "${REAL_LEDGER}" "${REAL_CONFIG_HOME}"; do
    if [ -f "${d}/${SENTINEL_NAME}" ]; then
      if [ "$(cat "${d}/${SENTINEL_NAME}")" != "$SENTINEL_CONTENT" ]; then
        echo "FAIL sentinel touched: ${d}/${SENTINEL_NAME}" >&2
        return 1
      fi
      rm -f "${d}/${SENTINEL_NAME}"
    fi
  done
  return 0
}

FAILED=0
FAILED_STEP=""

do_cast() { tob party cast "$LIVE_PARTY" --shape "$PARTY_SHAPE"; }
do_send() { tob agent "$LIVE_SEAT_LEAD" send "live-suite-1: reply with the single line LIVE-SUITE-OK and nothing else" --timeout 900; }
do_do_quest() {
  local q
  q=$(tob quest new "live-suite-1 disposable quest: drive a settled agent turn")
  tob quest sub "$q" "live-suite-1 disposable subquest: settle the driven turn" --worker "$LIVE_SEAT_LEAD"
  tob agent "$LIVE_SEAT_LEAD" do quest "$q" --timeout 900
}
do_poll() { tob council party "$LIVE_PARTY" "$POLL_MESSAGE" --deadline "$POLL_DEADLINE"; }

# The rune run-tag scan: every live process whose environment carries the run's
# TOB_SESSION_TAG value (the spawned sessions' tagged children, and the selftest
# the stop step's negative self-check spawns). `pgrep -f` could not see env-var-set
# processes, so the scan reads the process list through ps -E (BSD: -E prints the
# environment) and greps for the fixed tag prefix (ci-freeze-diagnostic).
# The pattern matches the bare run-tag prefix: the spawned rune sessions carry
# it as their TOB_SESSION_TAG env value (visible through ps -E) and the stop
# step's selftest process carries it in its env too. The awk skips any line
# carrying TOB_SCAN_PAT= (the scan pipeline's own environment would otherwise
# match itself).
taggedPids() {
  local pat="$LIVE_SESSION_TAG_PREFIX"
  ps -Eww -e -o pid=,command= | TOB_SCAN_PAT="$pat" awk 'index($0, ENVIRON["TOB_SCAN_PAT"]) > 0 && index($0, "TOB_SCAN_PAT=") == 0 { print $1 }' || true
}

do_stop() {
  local before after tagged
  if [ "$LIVE_BACKEND" = "rune" ]; then
    # The rune leg never consults hc (in-process sessions are invisible to it
    # and a hosted runner may not even have hc); its honest "before" is the
    # count of processes carrying the run's session tag.
    before="$(taggedPids | wc -l | tr -d ' ')"
  else
    before=$(tob hc -- ls --json | jq -r --arg p "$LIVE_SESSION_TAG_PREFIX" '[.terminals[]? | select((.name // "") | startswith($p)) | .address] | length')
  fi
  # Every seat this run spawned must go: the poll convenes both advisors and
  # interactive harness sessions persist across turns, so stopping only the
  # lead would leave the advisors live and fail the all-gone assertion.
  # The rune backend is process-local to the owning process (rune sessions are
  # IN-PROCESS to the RuneHarness that spawned them — no cross-process
  # persistence, so a later tob process cannot see or stop them) and the owning
  # process tears its rune sessions down before it exits, so a fresh-process
  # stop verb answers "no live session" even for a seat that was live: a stop's
  # own output proves nothing about a process that already exited. The rune leg
  # therefore asserts on the run tag below — after the stops, no process may
  # still carry the run's session tag (the tag outlives the owning process, so
  # a scan for it is the honest leak signal; the herdr leg keeps today: its
  # terminals persist, the stop verb's "stopped …" while live is the evidence,
  # and the all-gone count comes from the `hc` terminal list).
  tob agent "$LIVE_SEAT_LEAD" stop || { echo "FAIL stop: $LIVE_SEAT_LEAD"; return 1; }
  tob agent "$LIVE_SEAT_ADVISOR_A" stop || { echo "FAIL stop: $LIVE_SEAT_ADVISOR_A"; return 1; }
  tob agent "$LIVE_SEAT_ADVISOR_B" stop || { echo "FAIL stop: $LIVE_SEAT_ADVISOR_B"; return 1; }
  if [ "$LIVE_BACKEND" = "rune" ]; then
    # The tag assertion: each driven seat's spawned session carried the run's
    # session tag (TOB_SESSION_TAG=<spawn name>) into its PTY child, and the
    # owning process tears those sessions down before it exits — so after the
    # stops, NO process may still carry the tag. The re-query used before was
    # tautological: on a fresh process the rune backend answers "no live session"
    # by design (in-process sessions are invisible across processes and the
    # owning process reaps before it exits), so the re-query could not observe a
    # leak. The tag outlives the owning process, so a scan for it is the honest
    # leak signal the stop step asserts: none may remain after the stops.
    # Negative self-check (ci-freeze-diagnostic): the scan must SEE a process
    # that really carries the tag before it can honestly assert the run's stops
    # left none behind. Spawn a selftest process that carries the tag, wait for
    # the scan to find it, kill it, and assert the scan no longer sees it.
    # Prefer a real interpreter over the CLT python3 stub (a hosted runner's
    # /usr/bin/python3 refuses without xcode-select and forks Python.app late,
    # which raced the teardown). If no interpreter works, say so honestly and
    # run the all-gone assertion without the negative self-check.
    local selftest_bin=""
    for candidate in /usr/local/bin/python3 /opt/homebrew/bin/python3 python3 /usr/bin/python3; do
      if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys' 2>/dev/null; then
        selftest_bin="$candidate"
        break
      fi
    done
    if [ -z "$selftest_bin" ]; then
      echo "WARN stop: no working python3 for the tag-scan self-check; running the all-gone assertion without it"
    else
      env TOB_SESSION_TAG="${LIVE_SESSION_TAG_PREFIX}selftest" "$selftest_bin" -c 'import time; time.sleep(60)' &
      local selftest_pid=$!
      # The negative self-check: the scan must SEE a tagged process before it
      # can honestly assert the run's stops left none behind. On a busy runner
      # the interpreter can take a couple of seconds to appear in ps.
      local selftest_found="" selftest_wait=0
      while [ "$selftest_wait" -lt 100 ]; do
        selftest_found="$(taggedPids)"
        if [ -n "$selftest_found" ]; then break; fi
        sleep 0.1
        selftest_wait=$((selftest_wait + 1))
      done
      if [ -z "$selftest_found" ]; then
        echo "FAIL stop: the tag scan did not find the tagged selftest process carrying '$LIVE_SESSION_TAG_PREFIX' within the wait window; refusing the all-gone assertion"
        kill -9 "$selftest_pid" 2>/dev/null || true
        return 1
      fi
      if ! printf '%s\n' "$selftest_found" | grep -qw "$selftest_pid"; then
        echo "FAIL stop: the tag scan found '$selftest_found' but the spawned selftest pid is $selftest_pid; refusing the self-check"
        kill -9 "$selftest_pid" 2>/dev/null || true
        return 1
      fi
      echo "PASS stop: the tag scan found the tagged selftest process (pid $selftest_found) carrying '$LIVE_SESSION_TAG_PREFIX'"
      # Teardown: SIGKILL the direct child and sweep every pid the scan still
      # reports carrying the tag, until the scan is clean (4 s window).
      kill -9 "$selftest_pid" 2>/dev/null || true
      local selftest_left tries=0
      while [ "$tries" -lt 40 ]; do
        selftest_left="$(taggedPids)"
        [ -z "$selftest_left" ] && break
        for pid in $selftest_left; do kill -9 "$pid" 2>/dev/null || true; done
        sleep 0.1
        tries=$((tries + 1))
      done
      if [ -n "$selftest_left" ]; then
        echo "FAIL stop: the tagged selftest process was left alive by the teardown kill: $selftest_left"
        return 1
      fi
    fi
    tagged="$(taggedPids || true)"
    if [ -n "$tagged" ]; then
      echo "FAIL stop: processes still carrying the rune session tag '$LIVE_SESSION_TAG_PREFIX' after the stops: $tagged"
      return 1
    fi
    after=0
  else
    after=$(liveSessionsAfterStop)
  fi
  echo "stop: tagged sessions before=${before} after=${after}"
  [ "$after" -eq 0 ]
}

# The live-session count to assert after the stops, from the backend the run
# drove: the Herdr backend answers through the `hc` terminal list (HERDR-only
# visibility, scoped by the run's session tag prefix); on the rune leg the
# backend's own answer cannot see the run's in-process sessions (a fresh process
# answers "no live session" by design), so the rune leg asserts zero live
# sessions directly through the run-tag scan in `do_stop`.
liveSessionsAfterStop() {
  tob hc -- ls --json | jq -r --arg p "$LIVE_SESSION_TAG_PREFIX" '[.terminals[]? | select((.name // "") | startswith($p)) | .address] | length'
}
do_status() { tob agent status; }
do_ledger_verify() { tob ledger verify; }

run_step() {
  local name="$1"
  shift
  local out rc=0
  out=$("$@" 2>&1) || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "PASS ${name}"
    if [ -n "$out" ]; then printf '%s\n' "$out"; fi
  else
    echo "FAIL ${name}"
    if [ -n "$out" ]; then printf '%s\n' "$out"; fi
    FAILED=1
    FAILED_STEP="${FAILED_STEP:-${name}}"
  fi
}

cleanup() {
  local status=$?
  tob agent "${LIVE_SEAT_LEAD}" stop >/dev/null 2>&1 || true
  tob agent "${LIVE_SEAT_ADVISOR_A}" stop >/dev/null 2>&1 || true
  tob agent "${LIVE_SEAT_ADVISOR_B}" stop >/dev/null 2>&1 || true
  if ! check_sentinels; then
    FAILED=1
    FAILED_STEP="${FAILED_STEP:-sentinel}"
  fi
  rm -rf "$TMPROOT"
  if [ "$FAILED" -eq 1 ]; then
    echo "live-suite: first failing step: ${FAILED_STEP}" >&2
    exit 1
  fi
  return 0
}
trap cleanup EXIT

place_sentinels

FAILED=0
FAILED_STEP=""
run_step cast do_cast
run_step send do_send
run_step do-quest do_do_quest
run_step poll do_poll
run_step stop do_stop
run_step status do_status
run_step ledger-verify do_ledger_verify

if [ "$FAILED" -eq 1 ]; then
  exit 1
fi
exit 0
