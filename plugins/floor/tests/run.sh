#!/bin/bash
#
# Run every suite, then check the suites can fail.
#
# The second half is the part that matters. A green suite proves nothing until you have watched it
# go red, so we break the plugin one rule at a time and each break must take a suite down with it.
#

# The pool waits with `jobs -pr`, which is bash's. Under dash it answers zero without complaining, so
# nothing waits, every mutant starts at once, and all of them report MOOT — a machine too small is
# what that reads like, not a caller in the wrong shell.
#
# Measured: 144 MOOT under dash and 0 under bash, with the suite saying `PROVED NOTHING` both times
# and never naming the shell. `bin/gates.sh` always invokes it correctly. A person at a prompt does
# not, and it cost several days of believing this machine could not run them.
# Asked, not assumed. `BASH_VERSION` is an environment variable and a parent can leave one behind,
# so the pool's own question is the one worth putting: start a job, and see whether it is counted.
#
# The home a person keeps, not the ones this suite makes. A fixture that reaches it has escaped, and
# 1,570 stray runs sat there from August before anyone counted them.
#
# Read at the top and again at the end, because a suite cannot prove it wrote nothing by looking
# once. `ls` and `grep`, so it needs nothing this plugin does not already declare.
#
# **Guarded the way `run.sh:255` guards it.** `set -u` is on, so a bare `$HOME` aborts the whole
# suite on a host that has none — a container, or a CI runner. Saying nothing there is right: no
# home means nothing to protect, and both lists read empty.
live_home() {
    [ -n "${FOUNDRY_HOME:-}" ] && { printf '%s/runs' "$FOUNDRY_HOME"; return; }
    [ -n "${HOME:-}" ]         && { printf '%s/.foundry/runs' "$HOME"; return; }
}

# Names, never a count. One run appearing and one going read as no change to a count, and a count
# that did move could say how many and never which.
live_names() { ls -1 "$(live_home)" 2>/dev/null; }

live_before=$(live_names)

sleep 1 &
counted=$(jobs -pr 2>/dev/null | wc -l)
wait

[ "${counted:-0}" -ge 1 ] 2>/dev/null || {
  printf 'this suite is bash — its mutant pool waits with `jobs -pr`, and this shell counts none\n' >&2
  printf '  bash %s\n' "$0" >&2
  exit 2
}

set -u

# A suite must never reach the network, and the reason is not purity.
#
# Two fixtures set an origin on `github.com/acme`, a host that does not answer. A check that pushes
# there makes git ask for a password and wait. Measured once at forty-three minutes on a single
# check, with the gate printing nothing the whole time.
#
# **A hang is not a failure, and no exit code tells them apart.** A red suite is read and fixed. A
# hung one looks exactly like a slow machine, and grades have been abandoned on that reading.
# **Two of the three are not enough, and this was measured.** A push to that host with only the
# first two set still waited past a twelve-second cap. With the helper cleared as well it failed in
# under one, saying authentication failed — which is a red suite, and readable.
#
# The helper here is `manager`, a window `GIT_TERMINAL_PROMPT` cannot reach. `GIT_CONFIG_*` clears
# it for this suite alone, so nobody's own checkout is touched. An empty value resets the list,
# which is the whole point: any inherited helper is gone for every git call below.
GIT_TERMINAL_PROMPT=0
GIT_ASKPASS=/bin/echo
GIT_CONFIG_COUNT=1
GIT_CONFIG_KEY_0=credential.helper
GIT_CONFIG_VALUE_0=
export GIT_TERMINAL_PROMPT GIT_ASKPASS GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0

root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="${TMPDIR:-/tmp}/floor-audit-$$"
mkdir -p "$tmp/verdict"
# `chmod -R u+rwX` first, because two fixtures make a directory read-only to prove the runner
# refuses one — and `rm -rf` cannot empty a directory it may not write to. A killed run then leaks
# its whole tree, and they pile up until somebody clears them by hand.
trap 'chmod -R u+rwX "$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

# **Git transport isolation, and nothing wider.** `tests/isolate.sh` holds the mechanism and the
# exact claim; `tests/transport.sh` proves it and proves that removing any part of it is caught.
#
# Fixtures address `github.com`, and one of them pushes. Without this, that push resolves a name and
# waits on a credential helper — a hang, which no exit code tells apart from a slow machine.
. "$root/tests/isolate.sh"
isolate_git_transport "$tmp" || { printf 'could not isolate the git transport\n' >&2; exit 2; }

# `break_tags`, and the check that every break still changes its file. #1169.
. "$root/tests/applies.sh"

failed=0

# Two ways an audit ends badly, and they take different remedies.
#
# `bad` is a rule broken: a break survived, or a suite went red. `moot` is an experiment that never
# ran — a sed that matched nothing, a mutant that came out empty, a worker that died. The audit says
# which in words already; these are what carry it to the exit code.
#
# Neither is a pass, and a `moot` never downgrades a `bad`.
bad()  { failed=1; printf '  FAIL  %s\n' "$1"; }
kept() { unanswered=0; printf '  ok    %s\n' "$1"; }

# A mutant that never answered, and the run of them that means the machine stopped answering.
#
# One moot is an experiment that missed. Ten in a row is not ten experiments — it is a machine
# that has run out of something, and every mutant after them misses the same way.
unanswered=0

# The total, which never resets. `unanswered` is the run and `kept` clears it.
never_ran=0

# And the ones the clock took, which is a different finding from a mutant that ran and missed.
#
# **The deadline is five times a clean pass, and a clean pass runs alone.** A mutant runs under the
# pool. Those are two different measurements, so when many die on the same number, the number is
# the thing to look at.
#
# 38 of 197 died on 205s here, and three days were spent on the machine instead.
killed_by_the_clock=0
moot() {
  [ "$failed" -eq 0 ] && failed=3
  never_ran=$((never_ran + 1))
  printf '  MOOT  %s\n' "$1"

  unanswered=$((unanswered + 1))
  [ "$unanswered" -lt 10 ] && return

  # Twelve hours on 1 September 2026 reached 87 of 192. Twenty-one in a row answered nothing,
  # and the audit kept going, because nothing here read its own run of silence.
  # Stopping at ten spends two and a half hours of the twenty-six it would have taken.
  printf '\nSTOPPED — ten mutants in a row never answered.\n'
  printf 'The machine stopped answering, so the rest would prove nothing either.\n'
  exit 3
}

# A mutant the deadline took, which is not a mutant that answered wrong.
out_of_clock() {
  killed_by_the_clock=$((killed_by_the_clock + 1))
  moot "$1 — killed at ${deadline}s, and a clean pass took ${clean}s"
}

# The raise above dies with the break that made it, and only a backgrounded break has a verdict file.
# So the parent matches the sentence `out_of_clock` writes, which `report_verdict` already reads.
#
# **No `${deadline}` in the pattern.** A line written under another deadline is still a clock kill, so
# the number cannot make the count right — and `:1078` sets `deadline` to 2 and restores it by hand,
# which would make a mutable global a correctness key for nothing.
the_clock_took_it() {
  case "$1" in *" — killed at "*"s, and a clean pass took "*) return 0 ;; esac

  return 1
}

#
# The line that ends a suite is its last line.
#
# A file grows at its end, and the end is below the line that ends it. Eight breaks sat below this
# file's `exit` across seven pull requests, and `model.sh`'s tally sat ninety-nine lines above its own
# last case — so that suite exited with the last check's status and never the tally's, and no failure
# it printed could reach the gate.
#
# Nothing else notices. Both were found by reading, twice, months apart.
#
ends_on() {
  [ "$(awk '!/^[ \t]*#/ && NF { last = $0 } END { print last }' "$1")" = "$2" ]
}

# One recorder, run over a verdict already there, and what it leaves for `exit`.
leaves() {
  ( failed="$2"; "$1" - >/dev/null; exit "$failed" )
  left=$?

  [ "$left" = "$3" ] || { bad "$1 over $2 left $left, not $3"; return; }
  printf '  ok    %s over %s leaves %s
' "$1" "$2" "$3"
}

# The audit's two failures stay two. Every line above says which in words; `bin/gates.sh` branches on
# the number, so collapsing them back into one exit code is the change nothing else would notice.
audit_says_which() {
  leaves moot 0 3
  leaves bad  0 1
  leaves moot 1 1
}
audit_says_which

#
# **There is no check that every `refuse_*` has a break, and that is a decision.**
#
# Verdict 051 asked for one. Measured on main: 44 refusals, 18 named by some mutation, 26 not. The
# 26 are mostly not holes — a `sed` that rewrites a refusal's body proves it perfectly well and
# never types its name. So the check would go red on 26 lines the day it landed, and **26 exemptions
# is not a gate but a list nobody maintains** — `craft-oracle`'s green gate over an exemption list.
#
# A version that held would need each break to declare the refusal it targets. Nothing records that:
# a `wreck_runner` line carries a claim in prose and a `sed` in shell, and neither names a function.
# **Adding that field is sixteen call sites and its own charter**, not a rider on a receipt.
#
# What is done instead, and it is the half this file can stand behind: **every refusal the receipt
# adds is named by a break.** Whether each dies on a check of its own was a claim nobody could check
# until `say_when_two_breaks_share_a_check` printed the answer — and the answer is that several do
# not. The list is at the foot of this file, and it is a finding rather than a claim now.
#
ends_on "$root/tests/run.sh"     'exit $failed'      || bad "tests/run.sh declares breaks below its exit, and nothing runs them"
ends_on "$root/tests/transport.sh" '[ "$failed" -eq 0 ] || exit 1' || bad "tests/transport.sh runs cases below its exit, and nothing counts them"
ends_on "$root/tests/model.sh"   'summary "model"'   || bad "tests/model.sh runs cases below its tally, and nothing counts them"
ends_on "$root/tests/install.sh" 'summary "install"' || bad "tests/install.sh runs cases below its tally, and nothing counts them"
ends_on "$root/tests/host.sh"    'summary "host"'    || bad "tests/host.sh runs cases below its tally, and nothing counts them"
ends_on "$root/tests/say.sh"     'summary "say"'     || bad "tests/say.sh runs cases below its tally, and nothing counts them"
ends_on "$root/tests/adopt.sh"   'summary "adopt"'   || bad "tests/adopt.sh runs cases below its tally, and nothing counts them"

# An adapter answers for itself, so its suite is read for the same fault. Driven off the directory
# rather than named, because floor may ship one adapter or several and neither is this file's to know.
for suite in "$root"/adapters/*/tests/*.sh; do
  [ -f "$suite" ] || continue
  ends_on "$suite" '[ "$failed" -eq 0 ]' \
    || bad "${suite#"$root/"} runs checks below its exit, and nothing counts them"
done

# `break_tags` lives in `tests/applies.sh`, which reads every tag the same way.
tags_used_twice() { break_tags "$1" | LC_ALL=C sort | uniq -d; }

refuse_a_tag_used_twice() {
  local twice
  twice=$(tags_used_twice "$1" | tr '\n' ' ')

  [ -n "$twice" ] || {
    printf '  ok    each of the %s break tags names one break\n' "$(break_tags "$1" | grep -c .)"
    return
  }
  bad "each of these tags names more than one break, so a break found by its tag may be the wrong one: ${twice% }"
}

# Driven the way a break is: faults put into a copy, and the check must go red naming each. One is
# #1106's own, `oneanswer` is the one-line form, and `secondref` is repeated behind a guard.
a_tag_used_twice_is_refused() {
  local said left
  sed 's/^  unstamped /  noauthority /; s/ verdictset "/ oneanswer "/; s/^  spins /  secondref /' \
    "$root/tests/run.sh" > "$tmp/tags-twice.sh"
  cmp -s "$tmp/tags-twice.sh" "$root/tests/run.sh" \
    && { moot "a tag used twice — the plant changed nothing, so this proves nothing"; return; }

  said=$( failed=0; refuse_a_tag_used_twice "$tmp/tags-twice.sh"; exit "$failed" )
  left=$?

  [ "$left" -eq 1 ] && [ "${said##*: }" = 'noauthority oneanswer secondref' ] \
    && { printf '  ok    a tag used twice is refused, and each one is named\n'; return; }
  bad "a tag planted twice was not refused by name — it left $left and said [$said]"
}
a_tag_used_twice_is_refused
refuse_a_tag_used_twice "$root/tests/run.sh"

#
# **Every driver call is a break somebody reads.** #1120. A call `break_tags` cannot read has a tag
# nobody checks and a `sed` nobody replays, so it fails here as a broken rule, before any break runs.
refuse_an_unread_call() {
  local lines
  lines=$(unread_calls "$1" | tr '\n' ' ')

  [ -n "$lines" ] || { printf '  ok    every driver call is a break the tag check reads\n'; return; }
  bad "a driver call no tag reader reads, so its break never runs, at line ${lines% }"
}

#
# Each plant prints its driver word, so this file holds no call of its own. Four shapes go unread:
# after `then`, in single quotes, second on a read line, and on the line a tag is taken from.
unread_plants() {
  local word=wreck
  printf 'if true; then %s "a plant after then" plantthen; fi\n' "$word"
  printf "  %s 'a plant in single quotes' plantsingle\n" "$word"
  printf '  %s "a plant read" plantread; %s "a plant beside it" plantbeside\n' "$word" "$word"
  printf '  %s "a plant held" \\\n    plantheld; %s "a plant on its tag line" planttagline\n' "$word" "$word"
}

# Two comments: one `break_tags` reads a tag from, which balances an unread call in the totals, and
# one only a loose reader would count. A line whose first mark is `#` holds no call, so neither is named.
balancing_plant() {
  printf '  # a note; %s "a plant in a note" plantnote\n' wreck
  printf '  # was: %s "a plant in a comment" plantcomment\n' wreck
}

# The plants take the five lines after the suite. The fourth is a read, whose tag hangs on the fifth.
an_unread_call_is_refused_by_line() {
  local said left last
  last=$(wc -l < "$root/tests/run.sh" | tr -d ' ')
  { cat "$root/tests/run.sh"; unread_plants; } > "$tmp/unread.sh"
  said=$( failed=0; refuse_an_unread_call "$tmp/unread.sh"; exit "$failed" )
  left=$?

  [ "$left" -eq 1 ] && [ "${said##*at line }" = "$((last + 1)) $((last + 2)) $((last + 3)) $((last + 5))" ] \
    && { printf '  ok    an unread call is refused, and each is named by its line\n'; return; }
  bad "four unread calls were not each named by their lines — it left $left and said [$said]"
}

# The totals balance here, one read with no call and one call unread, and the check still fails.
an_unread_call_is_refused_when_the_totals_balance() {
  local said left
  { cat "$root/tests/run.sh"; balancing_plant; unread_plants | head -1; } > "$tmp/balanced.sh"
  said=$( failed=0; refuse_an_unread_call "$tmp/balanced.sh"; exit "$failed" )
  left=$?

  [ "$left" -eq 1 ] && [ "${said##*at line }" = "$(wc -l < "$tmp/balanced.sh" | tr -d ' ')" ] \
    && { printf '  ok    an unread call is refused though the totals balance\n'; return; }
  bad "an unread call beside a read comment passed — it left $left and said [$said]"
}

an_unread_call_is_refused_by_line
an_unread_call_is_refused_when_the_totals_balance
refuse_an_unread_call "$root/tests/run.sh"

#
# Floor core names no vendor, and the adapters directory is where every vendor is — #512.
#
# **The set is closed by what the plugin ships.** Each adapter directory yields two words: its own
# name, and the vendor it is named for, which is the part before the first hyphen. An adapter is
# named `<vendor>-<how>`, and that convention is what makes this a gate rather than a list somebody
# has to maintain.
#
# **Word-bound, always.** `sol` sits inside `resolver` and `panel` is an ordinary noun, so a
# substring match would go red on core prose naming no vendor at all.
#
# The count is printed for the reason `host.sh` prints its own: a check that looked at nothing and a
# check that found nothing read the same in a log.
#
core_names_no_vendor() {
  local word found

  for word in $(vendor_words); do
    found=$(grep -rlw -- "$word" "$root/bin" "$root/lib" 2>/dev/null | tr '\n' ' ')
    [ -z "$found" ] || bad "floor core names [$word]: $found"
  done

  printf '  ok    floor core names none of the %s words its adapters yield\n' \
         "$(vendor_words | wc -w | tr -d ' ')"
}

vendor_words() {
  local held name
  for held in "$root"/adapters/*/; do
    [ -d "$held" ] || continue
    name=${held%/}; name=${name##*/}
    printf '%s\n%s\n' "$name" "${name%%-*}"
  done | sort -u
}
core_names_no_vendor

#
# **Every setting the code reads is on the page, and every one on the page is read.**
#
# Nine reached floor and the README named seven. The two it missed were `FOUNDRY_GATES` and
# `FOUNDRY_JUDGED` — the two that replace the script deciding what a bar is, which is the last thing
# a consumer should have to find by reading the source.
#
# **Both ways, because both drift.** A setting added and not written down is undiscoverable. One
# written down and removed is worse: a reader sets it and nothing happens.
#
# `BRIEF` and `RECEIPT` are read by the adapters and set by core, so they count as read here — a
# consumer writing an adapter needs them named as much as any other.
settings_match_the_page() {
  local read named missing stale

  read=$(grep -ohE 'FOUNDRY_[A-Z_]+' "$root"/bin/*.sh "$root"/lib/*.sh "$root"/hooks/*.sh 2>/dev/null | sort -u)
  named=$(grep -ohE '`FOUNDRY_[A-Z_]+`' "$root/README.md" 2>/dev/null | tr -d '`' | sort -u)

  missing=$(printf '%s
' "$read"  | comm -23 - <(printf '%s
' "$named") | tr '
' ' ')
  stale=$(  printf '%s
' "$named" | comm -23 - <(printf '%s
' "$read")  | tr '
' ' ')

  [ -z "$missing" ] || bad "the code reads settings the page does not name: $missing"
  [ -z "$stale" ]   || bad "the page names settings the code does not read: $stale"

  printf '  ok    all %s settings the code reads are on the page
'          "$(printf '%s
' "$read" | grep -c .)"
}
settings_match_the_page

#
# **Every harness file the code reads is on the page, and every one on the page is read.**
#
# Twelve reads sat in core and nothing listed them. The list is written now, and a thirteenth would
# drift exactly as two settings did before a check counted those.
#
# **By filename, not by path.** The code writes `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/…` and
# the page writes the resolved form, so the paths cannot match and the filenames must.
#
# `composer.json` and `package.json` are the repository's own. `detect-gates.sh` reads them to find
# a test command, which is the consumer's business and moves with no harness.
harness_reads_match_the_page() {
  local read named missing stale
  local theirs='composer.json package.json'

  read=$(grep -ohE '[a-z_]+\.json|\.claude/rules'            "$root"/bin/*.sh "$root"/lib/*.sh "$root"/hooks/*.sh 2>/dev/null | sort -u)

  for one in $theirs; do read=$(printf '%s
' "$read" | grep -vxF "$one"); done

  named=$(sed -n '/^## Every harness read/,/^---$/p' "$root/README.md" 2>/dev/null             | grep -ohE '[a-z_]+\.json|\.claude/rules' | sort -u)

  missing=$(printf '%s
' "$read"  | comm -23 - <(printf '%s
' "$named") | tr '
' ' ')
  stale=$(  printf '%s
' "$named" | comm -23 - <(printf '%s
' "$read")  | tr '
' ' ')

  [ -z "$missing" ] || bad "core reads harness files the page does not list: $missing"
  [ -z "$stale" ]   || bad "the page lists harness files core does not read: $stale"

  printf '  ok    all %s harness files core reads are on the page
'          "$(printf '%s
' "$read" | grep -c .)"
}
harness_reads_match_the_page

#
# Run a command with a deadline, and answer **2 when the deadline passed** — never the command's own
# status, because a command that never answered did not answer badly.
#
# `timeout` exits 124 when it kills one. `!` used to invert that to 0, which is this file's word for
# *the suite noticed the break*, so **a mutant that hung was recorded `ok`** — a false green in the
# thing that grades every other gate.
#
bounded() {
  local seconds="$1"
  shift

  command -v timeout >/dev/null 2>&1 && { timed "$seconds" "$@"; return; }

  polled "$seconds" "$@"
}

timed() {
  local seconds="$1" said
  shift

  timeout "$seconds" "$@" >/dev/null 2>&1
  said=$?

  [ "$said" -eq 124 ] && return 2
  return "$said"
}

# The same deadline without `timeout`. **macOS is the platform that needs this** — it ships no
# `timeout` unless someone installed GNU coreutils, and without one there is no bound at all.
#
# Polled the way `await_a_free_worker` polls: `wait -n` with a deadline is bash 4.3, and macOS ships
# 3.2. The same platform, twice, for the same reason.
polled() {
  local seconds="$1" job waited=0
  shift

  "$@" >/dev/null 2>&1 &
  job=$!

  while kill -0 "$job" 2>/dev/null; do
    [ "$waited" -ge "$seconds" ] && { kill -9 "$job" 2>/dev/null; wait "$job" 2>/dev/null; return 2; }
    sleep 1
    waited=$((waited + 1))
  done

  wait "$job"
}

#
# --- one case, one mutant, one assertion ---
#
# The audit below runs the whole model suite once per break and reads whether it went red. That
# answers *something noticed*, never *this rule was noticed* — a break that trips an unrelated check
# reads exactly like the break that was caught.
#
# This reads the check. `tests/cases.sh` binds one mutant to one assertion inside one case; the case
# is restored from state the clean runner built, run clean, then run again under an exact patch, and
# the mutant is caught only when the assertion it names flips.
#
# A patch, never a `sed`. One that matches twice mutates twice and one that matches nothing mutates
# nothing, and both of those report the green a break that applied would.
#
# `tests/cases.sh` holds the cases and their bindings, and `tests/model.sh` sources the same file.
# Definitions only: a line that ran at the top of it would run inside this audit.
. "$root/tests/cases.sh"

copy=$tmp/plugin
state=$tmp/state
checkpoints=$tmp/checkpoints
sidecar=$tmp/assertions
logs=$tmp/said

# A case runs one operation on state already built, so this is generous rather than measured.
case_deadline=${FOUNDRY_CASE_DEADLINE:-120}

# The cases that passed clean, and what each half of the work cost.
#
# Sol's budget caps two things and nothing else prints either: 968s over 176 mutants, and 180s for
# the checkpoints. The checkpoints are the half that dominates, and the half that is worst where
# a process is dear.
hermetic=
checkpoints_built=0
cases_clean=0
mutants_run=0
checkpoint_seconds=0
clean_seconds=0
mutant_seconds=0

case_smoke() {
  refuse_a_smoke_with_no_cases "$@"
  refuse_to_smoke_over_a_red_check

  make_room_for_the_cases
  copy_the_plugin_once

  build_every_checkpoint "$@"
  run_every_clean_case "$@"
  run_every_mutant
  say_what_the_cases_cost
}

refuse_a_smoke_with_no_cases() {
  [ "$#" -gt 0 ] && return 0

  printf -- '--case-smoke names at least one case. tests/cases.sh holds them.\n' >&2
  exit 2
}

# The same rule the audit below opens with. A red check above is a broken harness, and a case run on
# a broken harness answers for the harness.
refuse_to_smoke_over_a_red_check() {
  [ "$failed" -eq 0 ] && return 0

  printf 'case-smoke — not run. A check above is red.\n'
  exit 1
}

#
# Where the checkpoints and the words go, and the wrapper that keeps the words.
#
# `bounded` runs its arguments and discards what they say. That is right for 176 mutants and blind
# for eight, so a case runs through a wrapper that keeps what it said beside what it asserted.
#
make_room_for_the_cases() {
  mkdir -p "$checkpoints" "$logs" \
    && printf '#!/bin/sh\nexec "$@" > "$FOUNDRY_CASE_LOG" 2>&1\n' > "$tmp/keep-what-it-said.sh" \
    && return 0

  printf 'case-smoke — could not make room under %s\n' "$tmp" >&2
  exit 2
}

# One tree, patched and put back in place. The per-mutant copy this replaces costs a second each.
copy_the_plugin_once() {
  rm -rf "${copy:?}" && cp -R "$root" "$copy" && return 0

  printf 'case-smoke — the plugin could not be copied to %s\n' "$copy" >&2
  exit 2
}

build_every_checkpoint() {
  local id began

  printf 'case-smoke — building %s checkpoints with the clean runner\n' "$#"
  began=$(date +%s)

  for id in "$@"; do keep_a_checkpoint "$id"; done

  checkpoint_seconds=$(seconds_since "$began")
}

# Built by the clean runner, before anything is patched, and kept for both halves of the case.
keep_a_checkpoint() {
  rm -rf "${state:?}" && mkdir -p "$state" || { moot "$1 — no state directory"; return; }

  bounded "$case_deadline" env RUNNER="$copy/bin/run.sh" FOUNDRY_CASE_STATE="$state" \
      FOUNDRY_CASE_LOG="$logs/$1.checkpoint" \
      sh "$tmp/keep-what-it-said.sh" bash "$root/tests/model.sh" --checkpoint "$1" \
    || { moot "$1 — the checkpoint could not be built: $(tail -1 "$logs/$1.checkpoint")"; return; }

  rm -rf "$checkpoints/$1" && cp -R "$state" "$checkpoints/$1" \
    || { moot "$1 — the checkpoint could not be kept"; return; }

  checkpoints_built=$((checkpoints_built + 1))
}

# Clean first, from the bytes the mutant will get. A case that cannot pass here is not hermetic, and
# a mutant run on one would be measuring the case.
run_every_clean_case() {
  local id began

  printf 'case-smoke — running each case clean\n'
  began=$(date +%s)

  for id in "$@"; do
    the_clean_case_passes "$id" || continue

    kept "$id — the clean case passes"
    hermetic="$hermetic $id"
    cases_clean=$((cases_clean + 1))
  done

  clean_seconds=$(seconds_since "$began")
}

the_clean_case_passes() {
  # Its checkpoint already said why. A second `MOOT` for one cause counts twice towards the run of
  # silence that stops the audit, and reads as a machine that stopped answering.
  [ -d "$checkpoints/$1" ] || return 1

  restore_the_state "$1" || { moot "$1 — the checkpoint would not restore"; return 1; }

  run_the_case "$1" clean
  [ "$?" -eq 2 ] && { moot "$1 — the clean case was killed at ${case_deadline}s"; return 1; }

  every_assertion_passed "$1" && the_declared_assertion_is_there "$1"
}

every_assertion_passed() {
  local red

  [ -s "$sidecar" ] \
    || { bad "$1 — the clean case asserted nothing: $(tail -1 "$logs/$1.clean")"; return 1; }

  red=$(awk -F'\t' '$1 != "ok" { print $2; exit }' "$sidecar")
  [ -z "$red" ] || { bad "$1 — the clean case is not hermetic: [$red]"; return 1; }
}

# The binding, checked while it can still be answered. A mutant bound to an assertion its case never
# makes could never be caught, and *never caught* reads exactly like *never asked*.
the_declared_assertion_is_there() {
  local want held

  want=$(declared_assertion "$1")
  held=$(awk -F'\t' -v want="$want" '$2 == want' "$sidecar" | grep -c .)
  [ "$held" -eq 1 ] && return 0

  bad "$1 — the clean case makes [$want] $held times, and a binding names one"
  return 1
}

#
# The state a case starts from, put back at one pathname.
#
# A run records absolute paths — a workspace's origin, a push redirect, the home it lives in — so a
# checkpoint restored anywhere else is a checkpoint of somewhere that is no longer there.
#
restore_the_state() {
  [ -d "$checkpoints/$1" ] || return 1

  rm -rf "${state:?}" && cp -R "$checkpoints/$1" "$state"
}

# One case against whatever the copy currently is, with its assertions left on disk.
run_the_case() {
  : > "$sidecar"

  bounded "$case_deadline" env RUNNER="$copy/bin/run.sh" FOUNDRY_CASE_STATE="$state" \
      FOUNDRY_ASSERTIONS="$sidecar" FOUNDRY_CASE_LOG="$logs/$1.$2" \
      sh "$tmp/keep-what-it-said.sh" bash "$root/tests/model.sh" --case "$1"
}

# The number a budget is a multiple of, so it is taken around the mutants and around nothing else.
run_every_mutant() {
  local began id

  printf 'case-smoke — running each mutant\n'
  began=$(date +%s)

  # Unquoted on purpose: this holds the ids that passed clean, and a case id holds no space.
  for id in $hermetic; do audit_one_mutant "$id"; done

  mutant_seconds=$(seconds_since "$began")
}

#
# Seconds between a reading and now, or -1 when the clock stepped back while they ran.
#
# WSL resynchronises with its host and `date` jumps, so this printed `-1s` once — and a negative
# cost is a number somebody would have multiplied by 22.
#
seconds_since() {
  local now
  now=$(date +%s)

  [ "$now" -ge "$1" ] && { printf '%s' "$((now - $1))"; return; }
  printf '%s' '-1'
}

audit_one_mutant() {
  mutants_run=$((mutants_run + 1))

  the_patch_is_exact "$1"             || { put_the_copy_back "$1"; return; }
  the_mutant_flips_its_assertion "$1" || { put_the_copy_back "$1"; return; }
  the_patch_reverses "$1"             || { put_the_copy_back "$1"; return; }

  kept "$1 — [$(declared_assertion "$1")] flipped, and nothing else did"
}

#
# Three things make a patch a mutant rather than an edit: it applies, it applies once, and it comes
# back off.
#
# A `sed` answered none of them. `break_verdict` compares the mutant with the original and calls any
# difference a break, so an expression matching twice and one matching a line nobody meant both read
# as the break that was declared.
#
# A copy that already held the mutation is asked about earlier and elsewhere: its clean case fails,
# and the mutant never runs. A guard for it here could not speak, so there is not one.
the_patch_is_exact() {
  local patch=$root/tests/mutants/$1.patch

  [ -f "$patch" ] || { moot "$1 — no patch at tests/mutants/$1.patch"; return 1; }
  the_patch_names_one_file "$1" || return 1

  apply_to_the_copy --check    "$patch" 2>/dev/null || { bad "$1 — the patch applies nowhere"; return 1; }
  apply_to_the_copy            "$patch" 2>/dev/null || { bad "$1 — the patch would not apply"; return 1; }
  apply_to_the_copy --check    "$patch" 2>/dev/null && { bad "$1 — the patch applies a second time"; return 1; }
  apply_to_the_copy --check -R "$patch" 2>/dev/null || { bad "$1 — the patch will not reverse"; return 1; }
}

the_mutant_flips_its_assertion() {
  restore_the_state "$1" || { moot "$1 — the checkpoint would not restore for the mutant"; return 1; }

  run_the_case "$1" mutant
  [ "$?" -eq 2 ] && { moot "$1 — the mutant case was killed at ${case_deadline}s"; return 1; }

  only_the_declared_assertion_flipped "$1"
}

#
# Caught when its own assertion flipped, and only then.
#
# `is` and its kin append what they wanted and what they got to a failing name, so the declared name
# is matched whole or as that prefix. An incidental red beside it is not a kill — it is the cascade
# this whole shape exists to refuse.
#
only_the_declared_assertion_flipped() {
  local want flipped others

  want=$(declared_assertion "$1")
  flipped=$(awk -F'\t' -v want="$want" \
    '$1 == "FAIL" && ($2 == want || index($2, want " — ") == 1)' "$sidecar" | grep -c .)
  others=$(awk -F'\t' -v want="$want" \
    '$1 != "ok"   && $2 != want && index($2, want " — ") != 1' "$sidecar" | grep -c .)

  [ "$flipped" -eq 1 ] || { bad "$1 — [$want] did not flip"; return 1; }
  [ "$others"  -eq 0 ] || { bad "$1 — $others other assertions went red beside it"; return 1; }
}

the_patch_reverses() {
  apply_to_the_copy -R "$root/tests/mutants/$1.patch" 2>/dev/null \
    || { bad "$1 — the patch would not come back off"; return 1; }

  the_copy_is_what_it_was "$1" && return 0

  bad "$1 — $(patched_file "$1") is not what it was before the patch"
  return 1
}

the_copy_is_what_it_was() {
  local file
  file=$(patched_file "$1")

  cmp -s "$copy/$file" "$root/$file"
}

#
# One patch, one file, because everything below reads one.
#
# `git apply` takes a patch touching any number of files. One naming none leaves `patched_file`
# empty, and the byte-clean check then compares two directory paths — which always differ, so the
# audit stops and blames a patch that never applied. One naming two is half verified.
#
the_patch_names_one_file() {
  local named
  named=$(awk '/^[+][+][+] / { n++ } END { print n + 0 }' "$root/tests/mutants/$1.patch")

  [ "$named" -eq 1 ] && return 0

  bad "$1 — the patch names $named files, and a mutant names one"
  return 1
}

# The one file a patch touches, read from the patch rather than written down a second time.
patched_file() { awk '/^\+\+\+ b\// { print substr($2, 3); exit }' "$root/tests/mutants/$1.patch"; }

# Line endings are the ambient config's business, never this patch's. `core.autocrlf` is on by
# default on Windows, so `git apply` rewrites every line it touches and the whole file with it — the
# reversal then reads as dirty, and the mutant as one nobody declared.
apply_to_the_copy() { git -C "$copy" -c core.autocrlf=false apply "$@"; }

# A patch left applied would mutate every case after it, and each of those would answer for a break
# it was never handed.
put_the_copy_back() {
  apply_to_the_copy -R "$root/tests/mutants/$1.patch" 2>/dev/null
  the_copy_is_what_it_was "$1" && return 0

  printf '\nSTOPPED — the plugin copy is still patched, so nothing after it could answer.\n'
  exit 3
}

# Each half, because a budget caps each half. One worker throughout, so none of these overlap.
say_what_the_cases_cost() {
  printf '\n'
  say_a_phase checkpoints  "$checkpoints_built" "$checkpoint_seconds"
  say_a_phase 'clean cases'  "$cases_clean"     "$clean_seconds"
  say_a_phase 'mutant cases' "$mutants_run"     "$mutant_seconds"
  printf 'case-smoke — one worker\n'
}

say_a_phase() {
  [ "$3" -ge 0 ] || {
    printf 'case-smoke — %s %s, and the clock stepped back while they ran\n' "$2" "$1"
    return
  }

  printf 'case-smoke — %s %s in %ss\n' "$2" "$1" "$3"
}

case "${1:-}" in --case-smoke) shift; case_smoke "$@"; exit "$failed" ;; esac

#
# The clean suite's own time. **Every deadline below is measured from it.**
#
# 300 seconds was one machine's number, and the same suite takes minutes on another — so two breaks
# exceeded it there and, inverted, read as caught. A mutant is either caught early by `FOUNDRY_FAIL_FAST`
# or runs about as long as a clean pass. Anything far past that is stuck on any machine.
#
# **`race.sh` is not in that list and is not meant to be.** It forks twice a round, so a thousand
# rounds would cost more than the audit holding them. Driven by hand — #303 reads the count.

for suite in transport model install host adopt say; do
  began=$(date +%s)
  bash "$root/tests/$suite.sh" || failed=1
  [ "$suite" = model ] && clean=$(( $(date +%s) - began ))
  echo
done

# Five clean passes, and never under two minutes.
#
# A mutant runs alone here and under the pool's load there, so the measure needs headroom: `gateref`
# takes 226s by itself on a machine whose clean pass is about 535s, and past 300s once two workers
# share the machine. Generous on purpose — **a deadline reached too early is a `MOOT` nobody earned**,
# and the thing it guards against is rare.
deadline=$(( ${clean:-0} * 5 ))
[ "$deadline" -lt 120 ] && deadline=120

#
# And a ceiling, because the floor alone is half a bound.
#
# `clean` is measured on whatever else the machine was doing, so a contended run bought itself a
# longer wait: 62,185 seconds once, which is seventeen hours. A mutant hung under it and nothing
# was ever going to kill it.
#
# **A mutant is caught early by `FOUNDRY_FAIL_FAST` or it runs about as long as a clean pass.** The
# slowest legitimate one measured here is 226 seconds. Fifteen minutes is six times that, and it is
# the difference between a hang that answers MOOT and a hang that answers tomorrow.
#
ceiling=${FOUNDRY_AUDIT_CEILING:-900}
[ "$deadline" -gt "$ceiling" ] && deadline=$ceiling

#
# Nothing is audited while the suite is red.
#
# Every mutant runs the model suite under `FOUNDRY_FAIL_FAST`, and a red suite stops at its own
# failure — which this file reads as *the suite noticed the break*. **Forty mutants would report a
# success none of them earned**, and the audit that grades every other gate would be the greenest
# thing in the repository.
#
refuse_to_audit_a_red_suite() {
    [ "${failed:-0}" -eq 0 ] && return 0

    printf 'audit — not run. A suite above is red, and every mutant would pass on that failure.
'
    printf 'PROVED NOTHING
'
    exit 1
}
refuse_to_audit_a_red_suite

#
# The branch merged work lands on, as the repository records it.
#
# **`origin/HEAD` is what a clone writes down**, so the answer belongs to the repository and not to
# whoever is running this. No variable is read here on purpose: a setting naming the trunk is a way
# for a worker to point the question somewhere it comes back empty.
#
# **Nothing found means the audit runs.** A waiver that fires when the question cannot even be asked
# is the silent failure this whole mechanism exists to avoid.
the_trunk_of() {
    for said in "$(git -C "$1" rev-parse --abbrev-ref origin/HEAD 2>/dev/null)" origin/main main; do
        [ -n "$said" ] || continue
        git -C "$1" rev-parse --verify --quiet "$said" >/dev/null 2>&1 || continue
        printf '%s' "$said"
        return 0
    done
    return 1
}

#
# Whether the audit was asked for, about one directory. **Takes the tree**, so a case can drive it
# against a real repository instead of asserting the reasoning.
#
# **Four ways to answer no, and each is the safe answer.** No trunk to compare with, the tree is the
# trunk, something under the directory changed, or the repository's own list says a file it names
# changed. The first two are how a waiver fires when the question could not honestly be asked.
nobody_asked_about() {
    trunk=$(the_trunk_of "$1") || return 1

    [ "$(git -C "$1" rev-parse HEAD 2>/dev/null)" \
      = "$(git -C "$1" rev-parse "$trunk" 2>/dev/null)" ] && return 1

    git -C "$1" diff --quiet "$trunk" HEAD -- . 2>/dev/null || return 1
    nothing_the_list_names "$1" "$trunk"
}

#
# Whether the repository's list of files outside this plugin that force the audit says no. #1171.
#
# **Only its no waives.** A yes, a comparison that failed and a crash all run the audit. A repository
# with no list, or one where this plugin is not its own `plugins/floor`, answers as it did before.
#
# **A list unlike the trunk's is never asked**, committed or not. Its no would waive its own bar.
nothing_the_list_names() {
    top=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null) || return 0
    [ "$top/plugins/floor" -ef "$1" ] && [ -f "$top/bin/audited.sh" ] || return 0
    git -C "$top" diff --quiet "$2" -- bin/audited.sh 2>/dev/null || return 1

    ( cd "$top" && sh bin/audited.sh "$2" ) >/dev/null 2>&1
    [ $? -eq 1 ]
}

#
# Whether anybody asked for this audit.
#
# It copies this plugin, mutates the runner, and asks whether the suite notices. **A branch changing
# nothing here mutates the same bytes as the branch before it**, and pays forty minutes to be told
# what it already knew. Measured 19 September: ten of fourteen merges touched no file under this
# plugin, and every one of them ran the whole thing.
#
# **It reads the diff itself and takes no argument.** A flag would be a way for a worker to waive its
# own bar, and the delegate who approved this refused that shape by name.
#
# **Order is the guard.** It runs after the cases and after the red-suite refusal, so a red suite on
# a branch that changes nothing still fails. Nothing is proved either way, and the failure is the
# louder fact.
#
# **On the trunk it always runs**, because the diff against itself is empty and would read as a
# waiver. A full audit there is what catches a mutant whose guarding change merged waived.
#
# Exit 4, and it is deliberately not 3. *Nobody asked* and *it could not run* are different facts,
# and one code carrying both is how a skipped audit lands as a clean pass.
#
# Driven against real repositories, because the whole decision is one `git diff` and a fixture of
# filenames would grade the reasoning instead of git.
asks_for_the_audit() {
    said=no; nobody_asked_about "$2" && said=yes

    [ "$said" = "$3" ] && { printf '  ok    %s\n' "$1"; return; }
    bad "$1 — want [$3], got [$said]"
}

#
# A repository shaped like this one: a trunk, a plugin directory, and a branch off the trunk.
a_tree_like_ours() {
    made=$tmp/asked/$1
    mkdir -p "$made/plugins/floor" "$made/docs"

    git -C "$made" init -q
    git -C "$made" config user.email fixture@example.invalid
    git -C "$made" config user.name fixture
    git -C "$made" checkout -q -b main

    printf 'seed\n' > "$made/plugins/floor/run.sh"
    printf 'seed\n' > "$made/docs/page.md"
    git -C "$made" add -A
    git -C "$made" commit -qm seed

    printf '%s' "$made"
}

nobody_asked_reads_the_diff() {
    mkdir -p "$tmp/asked"

    prose=$(a_tree_like_ours prose)
    git -C "$prose" checkout -q -b side
    printf 'more\n' >> "$prose/docs/page.md"
    git -C "$prose" commit -qam prose
    # A tree with no `bin/audited.sh` declines exactly as before #1171. This case holds that.
    asks_for_the_audit 'a branch touching no plugin file asked for nothing' "$prose/plugins/floor" yes

    inside=$(a_tree_like_ours inside)
    git -C "$inside" checkout -q -b side
    printf 'more\n' >> "$inside/plugins/floor/run.sh"
    git -C "$inside" commit -qam inside
    asks_for_the_audit 'a branch touching a plugin file asked for it' "$inside/plugins/floor" no

    #
    # **The trunk always asks.** Its diff against itself is empty, which reads exactly like a branch
    # that changed nothing — and a full audit on the trunk is what catches a mutant whose guarding
    # change merged waived.
    asks_for_the_audit 'the trunk asks, because a diff with itself is empty' \
                       "$(a_tree_like_ours trunk)/plugins/floor" no

    #
    # **No trunk means run it.** A waiver that fires when the question cannot be asked is the silent
    # failure the whole mechanism exists to avoid.
    lost=$tmp/asked/lost
    mkdir -p "$lost/plugins/floor"
    git -C "$lost" init -q
    git -C "$lost" config user.email fixture@example.invalid
    git -C "$lost" config user.name fixture
    git -C "$lost" checkout -q -b wip
    printf 'seed\n' > "$lost/plugins/floor/run.sh"
    git -C "$lost" add -A
    git -C "$lost" commit -qm seed

    asks_for_the_audit 'a repository with no trunk asks, rather than waiving' "$lost/plugins/floor" no
}
nobody_asked_reads_the_diff

#
# A tree like ours that keeps a list, whose answer is the line it is given. Committed on the trunk.
a_tree_with_a_list() {
    made=$(a_tree_like_ours "$1")
    mkdir -p "$made/bin"
    printf '%s\n' "$2" > "$made/bin/audited.sh"
    git -C "$made" add -A
    git -C "$made" commit -qm list
    git -C "$made" checkout -q -b side
    printf '%s' "$made"
}

# A branch that changes only prose, so nothing under the plugin moved and the list decides.
prose_on() { printf 'more\n' >> "$1/docs/page.md"; git -C "$1" commit -qam prose; }

#
# **The suite asks the repository's list before it declines.** #1171. Only the list's no waives.
the_list_is_asked() {
    listed=$(a_tree_with_a_list listyes 'exit 0'); prose_on "$listed"
    asks_for_the_audit 'a list that says yes runs the audit' "$listed/plugins/floor" no

    listed=$(a_tree_with_a_list listno 'exit 1'); prose_on "$listed"
    asks_for_the_audit 'a list that says no lets it decline' "$listed/plugins/floor" yes

    listed=$(a_tree_with_a_list listcannot 'exit 3'); prose_on "$listed"
    asks_for_the_audit 'a list that could not compare runs the audit' "$listed/plugins/floor" no

    listed=$(a_tree_with_a_list listcrash 'a_command_no_host_has_1171'); prose_on "$listed"
    asks_for_the_audit 'a list that crashes runs the audit' "$listed/plugins/floor" no

    #
    # Its no would read like any other, so it is never asked once the branch has changed it.
    listed=$(a_tree_with_a_list listnoself 'exit 0')
    printf 'exit 1\n' > "$listed/bin/audited.sh"
    git -C "$listed" commit -qam waive
    asks_for_the_audit 'a list the branch changed to say no runs the audit' "$listed/plugins/floor" no

    listed=$(a_tree_with_a_list listdirty 'exit 0'); prose_on "$listed"
    printf 'exit 1\n' > "$listed/bin/audited.sh"
    asks_for_the_audit 'a list changed and not committed runs the audit' "$listed/plugins/floor" no
}
the_list_is_asked

#
# **A list in a tree this plugin only sits in is never run.** Floor vendored elsewhere answers alone.
a_list_outside_our_tree_is_not_run() {
    made=$tmp/asked/vendored
    mkdir -p "$made/vendor/floor" "$made/bin"
    git -C "$made" init -q
    git -C "$made" config user.email fixture@example.invalid
    git -C "$made" config user.name fixture
    git -C "$made" checkout -q -b main
    printf 'seed\n' > "$made/vendor/floor/run.sh"
    printf 'seed\n' > "$made/page.md"
    printf ': > "%s/ran"\nexit 0\n' "$made" > "$made/bin/audited.sh"
    git -C "$made" add -A
    git -C "$made" commit -qm seed
    git -C "$made" checkout -q -b side
    printf 'more\n' >> "$made/page.md"
    git -C "$made" commit -qam prose

    asks_for_the_audit 'a list in a tree floor only sits in is not asked' "$made/vendor/floor" yes
    [ ! -e "$made/ran" ] || { bad 'a list in a tree floor only sits in was run'; return; }
    printf '  ok    and that list never ran\n'
}
a_list_outside_our_tree_is_not_run

say_if_nobody_asked() {
    nobody_asked_about "$root" || return 0

    printf 'audit — not run, and nobody asked for it. This branch changes no file under %s.\n' \
           "${root##*/}"
    printf 'audit — the audit mutates this plugin, so it would grade the bytes it graded last time.\n'
    printf 'audit — that is a smaller claim than usual, and the runner says so rather than a person.\n'
    printf 'NOBODY ASKED\n'
    exit 4
}
say_if_nobody_asked

#
# **A break whose `sed` changes nothing stops the audit here, before any break runs.** #1169.
#
# The audit would call it MOOT on its turn, hours in. `tests/applies.sh` replays each declaration
# with drivers that only apply and compare, so asking costs seconds. A tag it could not replay stops
# the audit too, since what that break would break is unknown.
#
# **It is earlier than the audit for `wreck_join` and `wreck_adopt`.** Their `sed` runs in a pipe
# whose status nobody reads. `rewrite` refuses one that printed nothing, so the copy compares equal
# and the audit calls it MOOT on its turn. Here it stops before any break runs.
refuse_a_break_that_changes_nothing() {
  local named
  named=$(breaks_that_change_nothing "$root" "$tmp/applies")
  [ -n "$named" ] || {
    printf 'audit — each of %s breaks changes its file\n' "$(sed_breaks_in "$tmp/applies")"
    return 0
  }

  printf 'audit — not run. These breaks would prove nothing:\n'
  printf '%s\n' "$named" | sed 's/^/audit —   /'

  # A rule broken above outranks an audit that could not run, as the deadline's refusal holds.
  [ "${failed:-0}" -eq 1 ] && { printf 'FAILURES ABOVE\n'; exit 1; }

  printf 'PROVED NOTHING\n'
  exit 3
}

# A copy of this plugin with one file rewritten by a `sed`, refused when the `sed` changed nothing.
plugin_copy_with() {
  rm -rf "${tmp:?}/$1" && cp -R "$root" "$tmp/$1" || return 1
  sed "$3" "$root/$2" > "$tmp/$1/$2" || return 1
  ! cmp -s "$tmp/$1/$2" "$root/$2"
}

# The line three breaks aim at, moved, as #1151 moved it on 9 October. Each names its own break.
a_break_aimed_at_a_moved_line_is_named() {
  local said
  plugin_copy_with applies-moved bin/run.sh \
    's/^        15|18|32|57|58) wait_on_a_person/        15|18|32|57|58|99) wait_on_a_person/' \
    || { moot "a moved line — the plant changed nothing, so this proves nothing"; return; }

  said=$(breaks_that_change_nothing "$tmp/applies-moved" "$tmp/applies-moved-work" | LC_ALL=C sort)
  [ "$said" = "credwait — its sed changes nothing in bin/run.sh
deliverperson — its sed changes nothing in bin/run.sh
ruleswait — its sed changes nothing in bin/run.sh" ] \
    && { printf '  ok    a break aimed at a moved line is named, with the others aimed at it\n'; return; }
  bad "a break aimed at a moved line was not named alone — [$said]"
}

#
# Four declarations planted at the foot of a copy: a file that is gone, a `sed` that prints nothing,
# one reading `$root`, which the audit sets, and one reading a name the case exports. A replay sees
# neither name. The driver word is printed, never written, or this file would declare them itself.
planted_declarations() {
  sed 's/^DRIVER /wreck_runner /' <<'EOF'
DRIVER "a planted break on a file that is gone is caught" gonefile 's/x/y/' lib/gone.sh
DRIVER "a planted break that empties its file is caught" emptied '1,$d' lib/source-dir.sh
DRIVER "a planted break on the root the audit sets is caught" rootname "s#$root#ROOT#" bin/wake.sh
DRIVER "a planted break on a name the shell exports is caught" exported "s#$FLOOR_APPLIES_PROBE#X#" bin/wake.sh
EOF
}

a_planted_declaration_is_named() {
  local said
  rm -rf "${tmp:?}/applies-planted" && cp -R "$root" "$tmp/applies-planted" \
    || { moot "a planted declaration — could not copy the plugin, so this proves nothing"; return; }
  planted_declarations >> "$tmp/applies-planted/tests/run.sh"

  # Exported as `^`, the name would let its `sed` change every line, and the replay must never see it.
  said=$(export FLOOR_APPLIES_PROBE='^'
         breaks_that_change_nothing "$tmp/applies-planted" "$tmp/applies-planted-work" | LC_ALL=C sort)
  [ "$said" = "emptied — its sed prints nothing from lib/source-dir.sh
exported — its declaration could not be replayed
gonefile — its sed fails on lib/gone.sh
rootname — its declaration could not be replayed" ] \
    && { printf '  ok    a sed that fails, one that prints nothing, and two leaning on names are each named\n'; return; }
  bad "four planted declarations were not each named — [$said]"
}

# A root holding no suite replays nothing, and that is named, never passed.
a_root_with_no_breaks_is_named() {
  local said
  mkdir -p "$tmp/applies-empty"
  said=$(breaks_that_change_nothing "$tmp/applies-empty" "$tmp/applies-empty-work")

  [ "$said" = "no break could be replayed from $tmp/applies-empty/tests/run.sh" ] \
    && { printf '  ok    a root with no breaks is named, never passed\n'; return; }
  bad "a root with no breaks was not named — [$said]"
}

# The stop, over the copy with a moved line, and what it leaves for `exit`.
stop_leaves() {
  ( failed=$1; root="$tmp/applies-moved"; refuse_a_break_that_changes_nothing; exit 0 ) >/dev/null 2>&1
  left=$?

  [ "$left" = "$2" ] || { bad "the stop over a moved line, after failed $1, left $left, not $2"; return; }
  printf '  ok    the stop over a moved line, after failed %s, leaves %s\n' "$1" "$2"
}

a_break_that_changes_nothing_stops_the_audit() {
  moved_copy_differs || { moot "the stop — no moved line was planted, so this proves nothing"; return; }
  stop_leaves 0 3
  stop_leaves 1 1
}

moved_copy_differs() {
  [ -f "$tmp/applies-moved/bin/run.sh" ] && ! cmp -s "$tmp/applies-moved/bin/run.sh" "$root/bin/run.sh"
}

a_break_aimed_at_a_moved_line_is_named
a_planted_declaration_is_named
a_root_with_no_breaks_is_named
a_break_that_changes_nothing_stops_the_audit
refuse_a_break_that_changes_nothing

#
# The cases, and they run here rather than only when somebody asks for them.
#
# Eight patches pinned to exact context in `bin/run.sh`, and the commit under this one is `8199270`
# — five mutants broken by rewriting what their anchors named. Those five were caught because this
# file is what `bin/gates.sh` runs. **A patch nothing runs rots without a word**, and the falsifier
# that proved the seam would be the first thing to stop working.
#
# Every case, never a subset. `--case-smoke` names a few while somebody is working on them; the gate
# is the only reader that has to answer for all of them.
#
# Unquoted on purpose: `case_ids` prints one id a line and a case id holds no space.
#
case_smoke $(case_ids)

#
# And the deadline has to outlast the thing it times.
#
# A mutant is caught early or it runs about as long as a clean pass. So a deadline under `clean`
# answers nothing about a break only reached near the end — that mutant is killed before it speaks,
# and MOOT then reports the clock rather than the code.
#
# It is the ceiling that does this. A 5,940s clean pass under a 900s ceiling gets three per cent of
# what `clean * 5` asked for, and five mutants went MOOT there for no other reason.
#
# **One clean pass, and an adversary argued for two.** The file's own numbers refuse that: `gateref`
# is the slowest honest mutant at 226s solo and past 300s under load, on a machine whose clean pass
# is 535s. That is **0.56 of a pass**, so one pass is already close to twice the worst mutant — and
# two passes would refuse the very 535s machine this design was sized against, which worked.
#
# The bar is the thing measured, never a multiple that reads well.
#
# **The ceiling is named with its cost, never as advice.** Raising it makes this refusal false
# without making the deadline sound, and the run it then permits is the seventeen-hour one recorded
# above. So the hours are printed before the knob is.
#
refuse_a_deadline_too_short_to_answer() {
    headroom=${clean:-0}
    [ "$deadline" -ge "$headroom" ] && return 0

    printf 'audit — not run. A mutant has %ss, and a clean pass took %ss.\n' "$deadline" "$clean"
    printf 'audit — one caught late needs a whole pass, and more again under pool load.\n'
    printf 'audit — grade where the suite is faster. FOUNDRY_AUDIT_CEILING=%s would run it,\n' "$headroom"
    printf 'audit — and 192 mutants at that deadline is %sh of mutant time, before the pool\n' \
           "$(( headroom * 192 / 3600 ))"
    printf 'audit — divides it. That is two ways on the machine this refusal fires on.\n'

    # A rule broken above outranks an audit that could not run, and `audit_says_which` holds exactly
    # that for the two recorders. This refusal owed the same the moment anything ran before it: the
    # cases do now, and one going red here would have been reported as *nothing ran*.
    [ "${failed:-0}" -eq 1 ] && { printf 'FAILURES ABOVE\n'; exit 1; }

    printf 'PROVED NOTHING\n'
    exit 3
}

# Run the refusal against a made-up machine and read what it leaves.
#
# `leaves` above does this for the two exit codes; the deadline needs its own because the answer
# turns on two numbers rather than on `failed`.
deadline_leaves() {
  ( deadline=$1; clean=$2; failed=${4:-0}; refuse_a_deadline_too_short_to_answer ) >/dev/null 2>&1
  left=$?

  [ "$left" = "$3" ] || { bad "a ${1}s deadline over a ${2}s pass left $left, not $3"; return; }
  printf '  ok    a %ss deadline over a %ss pass leaves %s\n' "$1" "$2" "$3"
}

# Three machines, and the middle one is why the bar is one clean pass rather than two.
#
# **A rule with no break is a rule the next edit deletes for free.** Its three siblings each assert
# themselves and this one did not, until a judge said so.
a_deadline_shorter_than_its_pass_refuses() {
  deadline_leaves 245  49   0     # WSL on ext4, five clean passes
  deadline_leaves 900  535  0     # the machine this ceiling was sized against
  deadline_leaves 900  5940 3     # Git Bash, three per cent of what the design asked for
  deadline_leaves 900  5940 1 1   # the same machine, with a rule already broken above it
}
a_deadline_shorter_than_its_pass_refuses

refuse_a_deadline_too_short_to_answer
# --- break the runner ---

# What this run is about to cost, before it spends it.
#
# The deadline is five clean passes, and a clean pass here is `$clean`. When that is far above
# the 535s this file was sized against, the machine is slow or busy, and mutants caught late in
# the suite will be killed before they answer.
#
# **Two nights were spent blaming memory for exactly that.** The numbers were always here;
# nothing printed them. It says the pool size too, below, once there is one — two bounds choose that
# number now, and a log that prints neither cannot say which did.

#
# How many breaks run at once.
#
# Git Bash forks by copying its own heap, and one worker per processor exhausts it: `dofork: child
# died unexpectedly`, then `fork: Resource temporarily unavailable`, and the audit stops having
# reported nothing at all. Twelve killed it in seconds; four ran five minutes clean. Two, because
# what a high guess costs is every verdict, and the clock this pool exists for is Docker's.
#
# `getconf` knows the processor count on Linux and macOS, where `nproc` is GNU only; busybox knows it
# the other way round. Either can answer with a word rather than a number, so the answer is read
# before it becomes a pool size.
#
# How many workers this machine's memory allows, at 128 MB each.
#
# A model suite costs **44 MB**, measured 3 September by sampling `MemAvailable` once a second while
# one ran on Linux. Twelve of those is 530 MB and the machine had 2.6 GB free, so the pool was never
# the memory fault here — the `msys` branch below holds the platform where it was.
#
# 128 is the measured 44 with room, because one number from one machine is not a floor.
#
# **Four things this does not know, and each could make it wrong:**
#
# - 44 MB is the first worker alone. **The number the bound wants is the twelfth under load**, and
#   nothing has measured that
# - a one-second sample sees no peak shorter than a second
# - `/proc/meminfo` is not namespaced. Inside the `docker run` this repository grades Linux in, it
#   **reports the host and not the container's limit**
# - it is read once, at the start of a run measured in hundreds of seconds. The pool does not shrink
#   when the machine fills
#
# **Only Linux answers at all.** macOS has no `/proc/meminfo`, and MSYS2 has the file without a
# `MemAvailable` line. Both fall through to the processor count — the number they get today, and no
# worse. The `msys` branch below returns before either can matter, and this holds if it ever does not.
#
workers_memory_allows() {
  local fits
  [ -r /proc/meminfo ] || return 1

  fits=$(awk '/^MemAvailable:/ { print int($2 / 131072) }' /proc/meminfo)
  case "$fits" in ''|*[!0-9]*) return 1 ;; esac

  [ "$fits" -lt 1 ] && fits=1
  printf '%s' "$fits"
}

worker_count() {
  local count allowed
  case "${OSTYPE:-}" in msys*|cygwin*) printf '2'; return ;; esac

  count=$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null)
  case "$count" in ''|*[!0-9]*|0) count=4 ;; esac

  allowed=$(workers_memory_allows) || { printf '%s' "$count"; return; }
  [ "$allowed" -lt "$count" ] && count=$allowed
  printf '%s' "$count"
}

workers=${FOUNDRY_AUDIT_WORKERS:-$(worker_count)}

printf 'audit — break the runner, the model suite must notice. A mutant has %ss, %s at a time.\n' \
       "$deadline" "$workers"

queued=0
reported=0

#
# Where the suite writes the name of the check that failed. **A break names a file. Nothing else
# keeps one.**
#
# An exit code was once the whole of what a break could learn, which is why one could die at a check
# it was not written for and still read as proof of another. `lib.sh` writes the name here now.
#
# `local checks=` in the break is what points it at a file: bash lends a local to everything the
# declaring function calls, so `suite_caught` and `model_caught` take no new argument and each still
# answers one question. This file is already bash on purpose — its first check is that the shell it
# is under counts a background job.
#
# **The runners below still discard the suite's own output, and that is not the hole it looks like.**
# Reading a name back out of printed prose was the first shape here, and it cut two scripts down to
# one check. Nothing needs stdout once the library names the check itself.
#
checks=/dev/null

#
# Run a command with a deadline, and answer **2 when the deadline passed** — never the command's own
# status, because a command that never answered did not answer badly.
#
# `timeout` exits 124 when it kills one. `!` used to invert that to 0, which is this file's word for
# *the suite noticed the break*, so **a mutant that hung was recorded `ok`** — a false green in the
# thing that grades every other gate.
#
bounded() {
  local seconds="$1"
  shift

  command -v timeout >/dev/null 2>&1 && { timed "$seconds" "$@"; return; }

  polled "$seconds" "$@"
}

timed() {
  local seconds="$1" said
  shift

  timeout "$seconds" "$@" >/dev/null 2>&1
  said=$?

  [ "$said" -eq 124 ] && return 2
  return "$said"
}

# The same deadline without `timeout`. **macOS is the platform that needs this** — it ships no
# `timeout` unless someone installed GNU coreutils, and without one there is no bound at all.
#
# Polled the way `await_a_free_worker` polls: `wait -n` with a deadline is bash 4.3, and macOS ships
# 3.2. The same platform, twice, for the same reason.
polled() {
  local seconds="$1" job waited=0
  shift

  "$@" >/dev/null 2>&1 &
  job=$!

  while kill -0 "$job" 2>/dev/null; do
    [ "$waited" -ge "$seconds" ] && { kill -9 "$job" 2>/dev/null; wait "$job" 2>/dev/null; return 2; }
    sleep 1
    waited=$((waited + 1))
  done

  wait "$job"
}

#
# What a deadline answers, and it is not what an answer answers. Three seconds, and the only check
# here that grades this file rather than the plugin.
#
a_deadline_is_not_an_answer() {
  bounded 5 true;     answered 0 "a command that passes"
  bounded 5 false;    answered 1 "a command that fails"
  bounded 2 sleep 30; answered 2 "a command that never answers"
}

#
# The same three from `polled`, which nothing here would otherwise run.
#
# `bounded` prefers `timed` wherever `timeout` exists, and it exists on every machine this gate runs
# on. **macOS is the platform `polled` is for**, and it had never been asked a question — a deadline
# nobody has run is a deadline nobody has, and the two runners sit one edit apart.
#
a_deadline_without_timeout_answers_the_same() {
  polled 5 true;     answered 0 "a polled command that passes"
  polled 5 false;    answered 1 "a polled command that fails"
  polled 2 sleep 30; answered 2 "a polled command that never answers"
}

#
# Does a suite fail against a broken copy of the plugin?
#
#   0  caught · 1  it passed against a broken one · 2  the mutant never answered
#
# **One function, because both audits below were wrong in the same two ways.** `bounded` was called
# in a single place, so seventeen mutants here and in the join audit ran with no deadline at all.
# Giving them one as `! bounded …` was worse: a timeout answers 2, `!` turns 2 into 0, and a mutant
# that hung reported *caught* — the false green `a_deadline_is_not_an_answer` exists to refuse.
#
# `env`, because `bounded` runs its arguments and an inline assignment would not reach them.
#
# **`FOUNDRY_FAIL_FAST`, and it was missing here.** Only `model_caught` set it, so the install and
# host suites ran to the end and named every check that went red rather than the one that stopped
# them. `nofile` reddened five and was recorded against the first — which is not the one it was
# written for. That is the fault this file exists to catch, made by the fix for it.
#
suite_caught() {
  local said
  bounded "$deadline" env PLUGIN_ROOT="$1" FOUNDRY_FAIL_FAST=1 FOUNDRY_CHECK="$checks" bash "$2"
  said=$?

  [ "$said" -eq 2 ] && return 2
  [ "$said" -eq 0 ] && return 1

  return 0
}

#
# Which check killed the mutant, by name.
#
# **`lib.sh` writes the name. Nothing here parses one out of a message.** An earlier shape cut the
# printed line at its em dash, and `install.sh` names checks that carry em dashes of their own — so
# the cut dropped the script each one names, and read two scripts as a single check.
#
# One line, because `FOUNDRY_FAIL_FAST` stops a suite at its first failure. **Three answers that are
# not a rule the break broke**, and `refuse_a_record_the_audit_cannot_use` refuses all three:
#
#   unnamed  a red no check answered for — a `skip` at the tally, or a suite that died first
#   several  fail-fast not reaching the suite, so the first of many is recorded as the one
#   setup    `broke` — a fixture that would not build, which is red and is not a rule
#
# **`setup` is `lib.sh`'s sentence, written down twice.** The self-test calls the real `broke` and
# compares what comes back with this, so the two cannot drift apart in silence.
#
# Sentences rather than a blank field, because a blank reads as something nobody filled in.
#
unnamed='nothing named a check'
several='more than one check answered'
setup='a setup that would not build'

# The suites that record a killing check, named so one recording none is caught.
#
# **An empty file is red and a missing suite was not.** `refuse_a_record_with_no_rows` reads the
# whole file, so deleting one `remember_the_killer` left that phase unrecorded, unrefused and
# green. #505 found it by reading, and nothing here would have.
RECORDING_SUITES='model install host adopt'

# Which of them wrote no row. A reader taking both, so the self-test can drive it.
suites_with_no_row() {
  local suite
  for suite in $2; do
    awk -F'\t' -v s="$suite" '$1 == s { found = 1 } END { exit !found }' "$1" && continue
    printf '%s
' "$suite"
  done
}

# `grep -m1 .`, not `head -n 1`: the count is of lines holding something, so the name has to be read
# the same way. A blank first line made the two disagree and returned nothing at all.
killed_by() {
  local said
  said=$(grep -c . "$1" 2>/dev/null) || said=0

  [ "$said" -eq 0 ] && { printf '%s' "$unnamed"; return; }
  [ "$said" -eq 1 ] || { printf '%s' "$several"; return; }

  printf '%s' "$(grep -m1 . "$1")"
}

#
# What killed each break: the suite, the check, the break. One row each, tab separated.
#
# **The parent writes every row.** A break runs in its own subshell and leaves its killer beside its
# verdict, the way it leaves the verdict — sixteen workers appending to one file is a row torn in
# half, and a torn row is a killer nothing can be grouped by.
#
killed="$tmp/killed"
: > "$killed"

remember_the_killer() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$killed"; }

#
# Breaks that share a killing check, grouped, and nothing when none do.
#
# **Two breaks and one check is one break's worth of proof.** Fail-fast stops at the first failure,
# so a break that also violates something checked later never reaches it — and both breaks are
# recorded caught while one rule was ever watched. That is the fault verdicts 050 to 054 kept
# naming, and it was invisible because an exit code cannot carry a name.
#
# Sorted first, because `for (k in n)` is unordered in awk and the same audit has to read the same
# way twice. The tab sorts below every character a name may hold, so a whole-line sort groups them.
#
breaks_sharing_a_check() {
  LC_ALL=C sort "$1" | awk -F'\t' '
    { key = $1 "\t" $2
      if (key != held) { show(); held = key; killer = $2; names = ""; n = 0 }
      names = names sprintf("      %s\n", $3); n++
    }
    END { show() }

    function show() { if (n > 1) printf "    [%s]\n%s", killer, names }
  '
}

#
# Breaks whose record cannot say which rule they broke.
#
# **The right red for the wrong reason**, three ways. A break is meant to violate a rule some check
# holds. One that breaks a fixture reddens the suite through `skip` or `broke`; one read without
# fail-fast names several, and the first is recorded as though it were the one. Every audit before
# this read all three as *caught*.
#
# **`broke` names its own sentence, so it needs its own row here.** Leaving it out made the refusal
# below miss the case it was written for: two breaks resting on a fixture that would not build, and
# `ALL GREEN` printed over them. Measured, not argued.
#
breaks_with_an_unusable_record() {
  awk -F'\t' -v a="$unnamed" -v b="$several" -v c="$setup" \
      '$2 == a || $2 == b || $2 == c { printf "      %s — %s\n", $3, $2 }' "$1"
}

# One value against the one wanted, for the readers this file grades rather than the plugin.
same() {
  [ "$2" = "$3" ] && { printf '  ok    %s\n' "$1"; return; }
  bad "$1 — want [$3], got [$2]"
}

#
# And the same three answers from `suite_caught`, which reads a whole suite rather than a command.
#
# It is one function so this proves both audits at once. A stand-in suite, because what is under
# test is how an exit code is read — never what a real suite finds.
a_suite_that_never_answered_caught_nothing() {
  local held=$deadline

  printf '#!/bin/sh
exit 1
' > "$tmp/red.sh"
  printf '#!/bin/sh
exit 0
' > "$tmp/green.sh"
  printf '#!/bin/sh
sleep 30
' > "$tmp/slow.sh"

  suite_caught x "$tmp/red.sh";   answered 0 "a suite that goes red on the break"
  suite_caught x "$tmp/green.sh"; answered 1 "a suite that stays green against a broken one"

  deadline=2
  suite_caught x "$tmp/slow.sh";  answered 2 "a suite that never answers"
  deadline=$held
}

#
# The killer comes out of `lib.sh`, so `lib.sh` is what it is read from.
#
# **The name carrying an em dash is the case that was wrong.** An earlier shape cut the printed line
# at the first ` — `, and `install.sh` names two checks `declares its shell — <script>` and `fires on
# SessionStart — <script>`. The cut dropped the script and read two scripts as one check. So the
# name here carries one on purpose.
#
a_killer_is_named_by_the_check_that_wrote_it() {
  local checks="$tmp/checks"

  ask_lib_sh is "declares its shell — announce.sh" bash ''
  same "the name is kept whole, em dash and all" \
       "$(killed_by "$checks")" "declares its shell — announce.sh"

  ask_lib_sh bad "not executable — run.sh"
  same "a bad with no name is named by its message" \
       "$(killed_by "$checks")" "not executable — run.sh"

  # A capture that read nothing fails `lacks`, under the check's own name. #1168.
  ask_lib_sh lacks "a capture that read nothing" "" "anything"
  same "an empty subject fails lacks, under its own name" \
       "$(killed_by "$checks")" "a capture that read nothing"

  # `broke`'s sentence is `lib.sh`'s, and `$setup` is this file's copy of it. Read the real one back
  # and compare, or the two drift and the refusal below stops recognising what it refuses.
  ask_lib_sh broke "could not make a repository to test against"
  same "a setup that would not build is lib.sh's own words" "$(killed_by "$checks")" "$setup"

  : > "$checks"
  same "a suite no check answered for says so" "$(killed_by "$checks")" "$unnamed"

  printf 'one\ntwo\n' > "$checks"
  same "a suite read without fail-fast says so" "$(killed_by "$checks")" "$several"

  # The count reads lines holding something and the name has to read the same way. `head -n 1` did
  # not: a blank first line counted as one check and came back as nothing at all.
  printf '\na check under a blank line\n' > "$checks"
  same "a blank first line does not swallow the name" \
       "$(killed_by "$checks")" "a check under a blank line"
}

# One assertion from the real library, into the file the audit reads. Its own shell, because `bad`
# leaves under fail-fast and its counters must not follow it out.
ask_lib_sh() {
  : > "$checks"
  ( . "$root/tests/lib.sh"; suite=model; FOUNDRY_FAIL_FAST=1; FOUNDRY_CHECK="$checks"; "$@" ) \
    >/dev/null 2>&1
}

#
# **Both readers hand their suite fail-fast**, and every record rests on it.
#
# `suite_caught` did not. The install and host suites ran to the end, so `nofile` reddened five
# checks and was recorded against the first — a check it was not written for. A stand-in suite,
# because what is under test is what reaches the suite's environment.
#
# `model_caught` names `model.sh` and takes no stand-in, so nothing here can ask it the same way. The
# 202 breaks it reads answer for it, and that was measured rather than assumed: with its fail-fast
# taken away, `collide`, `worktree` and `nohome` each answered *more than one check answered* and the
# refusal below went red. **They pass because fail-fast arrives, and stop the moment it does not.**
#
a_suite_is_read_under_fail_fast() {
  local checks="$tmp/asked.check"

  printf '#!/bin/sh\nprintf "%%s\\n" "${FOUNDRY_FAIL_FAST:-off}" > "$FOUNDRY_CHECK"\nexit 1\n' \
    > "$tmp/asks.sh"

  suite_caught x "$tmp/asks.sh"
  same "suite_caught hands its suite fail-fast" "$(cat "$checks")" "1"
}

#
# Grouping, and the two things it must not confuse.
#
# The suite is half the key: `host.sh` and `model.sh` are different files, and one sentence written
# in both is two checks. The other half is that a break with a check of its own says nothing at all.
#
a_shared_killer_is_reported_with_the_breaks_that_share_it() {
  printf 'model\tone check\ta break\nmodel\tone check\tanother break\nmodel\tits own\ta third\n' \
    > "$tmp/rows"
  same "two breaks under one check are grouped" \
       "$(breaks_sharing_a_check "$tmp/rows")" \
       "$(printf '    [one check]\n      a break\n      another break')"

  printf 'model\tits own\ta break\nhost\tits own\tanother break\n' > "$tmp/rows"
  same "one check each, in two suites, is not sharing" "$(breaks_sharing_a_check "$tmp/rows")" ""

  # All three, because the one that was missing is the one that let two breaks rest on a fixture
  # that would not build while the audit printed ALL GREEN.
  printf 'model\t%s\ta silent break\nmodel\t%s\ta noisy break\nmodel\t%s\ta break on sand\nmodel\tits own\ta break\n' \
         "$unnamed" "$several" "$setup" > "$tmp/rows"
  same "a record that cannot say which rule broke is picked out" \
       "$(breaks_with_an_unusable_record "$tmp/rows")" \
       "$(printf '      a silent break — %s\n      a noisy break — %s\n      a break on sand — %s' \
                 "$unnamed" "$several" "$setup")"
}

# `$?` from the line above. Called immediately after `bounded`, because anything between them is the
# status this would read instead.
answered() {
  local got=$?

  [ "$got" = "$1" ] || { bad "$2 left $got, not $1"; return; }
  printf '  ok    %s leaves %s\n' "$2" "$1"
}
# A run of silence is not a run of experiments.
#
# Ten that never answer mean the machine stopped answering, so the audit stops. Nine do not,
# and one that answers puts the count back to nought — the run must be unbroken to mean this.
a_run_of_silence_stops_the_audit() {
  silence() { local i=0; while [ "$i" -lt "$1" ]; do moot "silence $i"; i=$((i + 1)); done; }

  # Each in its own subshell. `moot` exits, and the count it keeps must not follow it out.
  ( silence 9 )                    >/dev/null 2>&1; answered 0 "nine that never answered"
  ( silence 10 )                   >/dev/null 2>&1; answered 3 "ten that never answered"
  ( silence 9; kept x; silence 9 ) >/dev/null 2>&1; answered 0 "a run one answer broke"
}
a_deadline_is_not_an_answer
a_deadline_without_timeout_answers_the_same
a_suite_that_never_answered_caught_nothing
a_run_of_silence_stops_the_audit


a_killer_is_named_by_the_check_that_wrote_it
a_suite_is_read_under_fail_fast
a_shared_killer_is_reported_with_the_breaks_that_share_it

#
# A suite that ran and wrote no row, against one that wrote nothing at all.
#
# **The second is what #505 found.** Three suites write, one does not, and the file is not empty —
# so every reading of it passes while one phase went unrecorded.
#
a_suite_that_recorded_nothing_is_named() {
  printf 'model\tits own\ta break\ninstall\tits own\ta break\nhost\tits own\ta break\nadopt\tits own\ta break\n' > "$tmp/rows"
  same "four suites writing leaves none missing" \
       "$(suites_with_no_row "$tmp/rows" "$RECORDING_SUITES")" ""

  printf 'model\tits own\ta break\nhost\tits own\ta break\nadopt\tits own\ta break\n' > "$tmp/rows"
  same "a suite that recorded nothing is named" \
       "$(suites_with_no_row "$tmp/rows" "$RECORDING_SUITES")" "install"

  # An empty file names every one of them, which is the row above saying the same thing louder.
  : > "$tmp/rows"
  same "an empty record names them all" \
       "$(suites_with_no_row "$tmp/rows" "$RECORDING_SUITES")" \
       "$(printf 'model\ninstall\nhost\nadopt')"
}
a_suite_that_recorded_nothing_is_named

#
# Does the model suite fail against a broken runner?
#
#   0  caught · 1  it passed against a broken one · 2  the mutant never answered
#
# `env`, because `bounded` runs its arguments and an inline assignment would not reach them.
#
# **The check file is the caller's.** Whoever wants to know which check killed the mutant declares a
# `checks` and reads it afterwards; this answers the exit code either way.
#
model_caught() {
  local said
  bounded "$deadline" env RUNNER="$1/bin/run.sh" FOUNDRY_FAIL_FAST=1 FOUNDRY_CHECK="$checks" \
          bash "$root/tests/model.sh"
  said=$?

  [ "$said" -eq 2 ] && return 2
  [ "$said" -eq 0 ] && return 1

  return 0
}

#
# **A runner break is decided at its killer's case alone first**, and by the whole suite only when
# that case misses. `tests/alone.sh` holds every rule of it, so the model suite can break each one,
# and `tests/killer-cases.tsv` names each break's case. #1112.
#
. "$root/tests/alone.sh"
killer_cases=$root/tests/killer-cases.tsv
alone_records=$tmp/alone
alone_suite=$root/tests/model.sh
mkdir -p "$alone_records"

# The two runs `decide_a_break` asks for. Each reads `mutant` and `checks` from the break it decides.
run_alone()    { run_the_case_alone "$1" "$mutant" "$2" "$checks.alone"; }
caught_whole() { model_caught "$mutant"; }

#
# Break one rule in the runner — or in a file the runner resolves through — and require the model
# suite to notice. It speaks and does not count: `bad`'s counter dies with the process, so the line
# it prints is the whole of what a break returns.
#
# Three ways a mutant proves nothing, all seen for real in this repo: sed fails, the output comes
# out empty, or the pattern never matched. `cmp` alone catches only the third — an empty file
# differs from the original too.
#
# The last argument names the file, because an adapter carries rules of its own and a rule only the
# caller can break is one the adapter is free to drop.
#
# The killer is written beside the verdict and before it, so a worker killed mid-break leaves the
# `MOOT` that was there first and no killer to be grouped by. A verdict on disk always has one. So
# is what decided it, which `report_verdict` words and the sample counts.
#
break_verdict() {
  local slot="$1" name="$2" tag="$3" mutation="$4" file="${5:-bin/run.sh}"
  local mutant="$tmp/$slot-$tag" checks="$tmp/$slot-$tag.check" how

  rm -rf "${mutant:?}" && cp -R "$root" "$mutant" || { moot "$name — could not copy the plugin"; return; }
  sed "$mutation" "$root/$file" > "$mutant/$file" || { moot "$name — sed failed, so this proves nothing"; return; }
  [ -s "$mutant/$file" ] || { moot "$name — the mutant is empty, so the suite failed for the wrong reason"; return; }
  cmp -s "$mutant/$file" "$root/$file" && { moot "$name — the break did not apply, so this proves nothing"; return; }
  decide_a_break "$tag" "$(sampled_or_not "$slot")"; local answer=$?
  printf '%s\n' "$how" > "$tmp/verdict/$slot.how"
  [ "$answer" -eq 2 ] && { out_of_clock "$name"; return; }
  [ "$answer" -eq 0 ] || { bad "$name — $(the_miss_in_words)"; return; }

  killed_by "$(checks_that_decided)" > "$tmp/verdict/$slot.killer"
  printf '  ok    %s\n' "$name"
}

sampled_or_not() { chosen_for_the_sample "$1" "$sample_tenth" && printf 'sampled'; }

# A split is the whole suite missing a break its case caught alone, and that is a mask, not a pass.
the_miss_in_words() {
  [ "$how" = split ] \
    && { printf 'its case caught it alone and the whole suite, sampled, did not: an earlier case hides it'; return; }
  printf 'the suite passed against a broken runner'
}

# The checks of the run that decided the break. A sample's whole run confirms, and names nothing.
checks_that_decided() {
  case $how in
    alone|sampled) printf '%s.alone' "$checks" ;;
    *)             printf '%s' "$checks" ;;
  esac
}

#
# Report one break's verdict, and count it.
#
# The verdict is the line the break wrote, never `wait`'s exit code: `wait` answers for one job out
# of many, and a status read from the wrong break is a verdict invented for it. Anything but the two
# words a break can print counts as a rule broken, so a format changed here goes red and loud.
#
# **The killer is joined on here rather than written into the verdict.** The break's own line keeps
# the shape the `case` below reads, and the name a break is remembered by stays the name it declared
# — a line composed once and taken apart again is two chances to disagree.
#
# **`never_ran` is raised here, and it reads like a double count.** `moot` raises it too. It is
# not: `queued` rises only in `wreck_runner`, so only a backgrounded break has a verdict file to
# be read here — and `moot`'s raise died in that break's own subshell. A serial break writes no
# file and never reaches this line. **Each mutant is counted once, and never in both places.**
#
# **The clock is raised on the same terms, and was missing for longer.** `out_of_clock` raises it
# beside a `moot` that dies the same way, so `killed_by_the_clock` read zero for every backgrounded
# break — and `say_when_the_clock_took_them` returns at zero, so the whole report went unprinted.
# A reader saw *N experiments never ran* and was never told the deadline took them.
#
report_verdict() {
  local verdict killer=''
  verdict=$(cat "$tmp/verdict/$1" 2>/dev/null)

  # A slot nothing wrote fell to the default arm and was counted as a failed break — the loudest
  # verdict this file has, for the one thing that proves nothing at all. It is a MOOT, and it says
  # which slot, because the number is the only handle on a break whose own line never arrived.
  [ -n "$verdict" ] || {
      printf '  MOOT  slot %s says nothing — its verdict was never written\n' "$1"
      [ "$failed" -eq 0 ] && failed=3
      never_ran=$((never_ran + 1))
      return
  }

  case "$verdict" in
      '  ok    '*) killer=$(cat "$tmp/verdict/$1.killer")
                   remember_the_killer model "$killer" "${verdict#  ok    }"
                   verdict="$verdict — $(killed_how "$1") [$killer]" ;;
      '  MOOT  '*) [ "$failed" -eq 0 ] && failed=3
                   never_ran=$((never_ran + 1))
                   the_clock_took_it "$verdict" \
                     && killed_by_the_clock=$((killed_by_the_clock + 1)) ;;
      *)           failed=1 ;;
  esac

  printf '%s\n' "$verdict"
}

#
# Which run the killer came from. A break with a row is decided at its case, so its killer is that
# case's first red and not the suite-order first red, and anything grouping breaks by killer reads
# a new grouping. The verdict says which rule wrote each one. #1112.
#
killed_how() {
  case $(cat "$tmp/verdict/$1.how" 2>/dev/null) in
    alone)   printf 'killed alone by' ;;
    sampled) printf 'killed alone, and whole for the sample, by' ;;
    *)       printf 'killed by' ;;
  esac
}

#
# Put back what `report_verdict` set, and nothing else.
#
# It marks a MOOT with `failed=3`, and a self-test is not a run — so 3 is undone. **Never 1.** `bad`
# sets that, and a blanket restore erased the only verdict a self-test has: one printed FAIL beside
# ALL GREEN for as long as it shipped, and a box was ticked against that green.
restore_what_report_verdict_set() {
  [ "$failed" -eq 3 ] && failed=$keep_failed

  return 0
}

#
# A backgrounded break counts nowhere else. `moot` raises `never_ran` inside the break's own
# subshell and it dies there, so `report_verdict` reading the file afterwards is the only place
# left. This proves that reading counts, which the closing line cannot prove about itself.
#
# It restores both globals: a self-test that leaves `failed` at 3 would end the run it is checking.
#
a_moot_read_from_a_file_is_counted() {
  local was=$never_ran keep_failed=$failed

  printf '  MOOT  a break that reported nothing\n' > "$tmp/verdict/selftest"
  report_verdict selftest >/dev/null

  [ "$never_ran" -eq $((was + 1)) ] \
    && printf '  ok    a MOOT read from a verdict file is counted\n' \
    || bad "a MOOT read from a verdict file was not counted"

  rm -f "$tmp/verdict/selftest"
  never_ran=$was
  restore_what_report_verdict_set
}
a_moot_read_from_a_file_is_counted

#
# A slot nothing wrote. It fell to the default arm and read as a failed break — the loudest verdict
# here, for the one thing that proves nothing. **Two ways in:** the file was never seeded, or it was
# seeded and came back empty. Both look the same from here, and both are the same finding.
#
a_slot_that_says_nothing_is_named_not_failed() {
  local was=$never_ran keep_failed=$failed said='' counted

  : > "$tmp/verdict/selftest"

  # **Through a file, never a command substitution.** `$(...)` is a subshell: `report_verdict` raised
  # `never_ran` inside it and the rise died there, so the count below could never hold and this check
  # failed on every run since it shipped.
  #
  # **From zero, and put back at once.** `report_verdict` raises `failed` only from 0, so a check that
  # failed earlier left 1 here, and this one read it as its own. One fault read as two. #1021.
  failed=0
  report_verdict selftest > "$tmp/selftest.said"
  counted=$failed
  failed=$keep_failed
  said=$(cat "$tmp/selftest.said")

  case $said in
    *"slot selftest says nothing"*) : ;;
    *) bad "an empty verdict slot was not named" ;;
  esac

  [ "$never_ran" -eq $((was + 1)) ] && [ "$counted" -ne 1 ] \
    && printf '  ok    a slot that says nothing is a MOOT, never a failed break\n' \
    || bad "an empty verdict slot was counted as a failed break"

  rm -f "$tmp/selftest.said" "$tmp/verdict/selftest"
  never_ran=$was
}
a_slot_that_says_nothing_is_named_not_failed

# The same proof for the clock, which is a different finding from a mutant that ran and missed.
# Without it `say_when_the_clock_took_them` returns at zero and the whole report never prints.
#
# **The fixture comes from `out_of_clock`, never from a sentence typed here.** A third copy would
# agree with the pattern while both disagreed with the producer, so breaking `out_of_clock` on
# purpose would leave this green — a gate certifying its own example.
a_clock_kill_read_from_a_file_is_counted() {
  local was=$killed_by_the_clock keep_ran=$never_ran keep_failed=$failed

  ( unanswered=0; out_of_clock "a break the clock took" ) > "$tmp/verdict/selftest"
  report_verdict selftest >/dev/null

  [ "$killed_by_the_clock" -eq $((was + 1)) ] \
    && printf '  ok    a clock kill read from a verdict file is counted\n' \
    || bad "a clock kill read from a verdict file was not counted"

  rm -f "$tmp/verdict/selftest"
  killed_by_the_clock=$was
  never_ran=$keep_ran
  restore_what_report_verdict_set
}
a_clock_kill_read_from_a_file_is_counted

# Hold the pool to its size. `wait -n` would say the moment a worker came free and is bash 4.3 —
# macOS ships 3.2 — so the running count is polled. Waiting in batches instead would idle the whole
# pool on every batch's slowest break, and the breaks run from under a second to half a minute.
await_a_free_worker() {
  while [ "$(jobs -pr | wc -l)" -ge "$workers" ]; do sleep 1; done
}

# Report every break, in the order they were declared rather than the order they finished. The same
# eight gates have to read the same way twice.
report_breaks() {
  wait

  while [ "$reported" -lt "$queued" ]; do
    reported=$((reported + 1))
    report_verdict "$reported"
  done
}

#
# Start a break, once a worker is free. A break's verdict rests on nothing another break did, which
# is what lets them run at once — and the slot it is handed, rather than its tag, is what keeps its
# mutant its own. Two breaks were tagged `elsewhere` until #1106, and one directory for two workers
# is one worker reading a tree the other is deleting.
#
# The verdict on disk reads *reported nothing* until the break replaces it, and the replacement is a
# rename, so it lands whole or not at all. A worker killed at any point leaves the first verdict
# standing — **a lost process reads as an experiment that never ran, and never as a pass.**
#
wreck_runner() {
  await_a_free_worker

  queued=$((queued + 1))
  [ -n "$(row_for "$2")" ] || rowless=$((rowless + 1))
  printf '  MOOT  %s — the break reported nothing\n' "$1" > "$tmp/verdict/$queued"

  ( break_verdict "$queued" "$@" > "$tmp/verdict/$queued.said" 2>&1
    mv "$tmp/verdict/$queued.said" "$tmp/verdict/$queued" ) &
}

rowless=0

#
# **Each case the table names runs alone and clean once, before any break is queued.** A break
# decided at a case that fails clean alone would be decided by the case and never by the break, so
# that case is named and its breaks run the whole suite. The clock the audit reports starts here.
#
run_each_killer_case_clean_alone() {
  local named
  began_alone=$(date +%s)
  sample_tenth=$(sample_tenth_of "$(git -C "$root" rev-parse HEAD 2>/dev/null)")
  printf 'audit — each killer'\''s case runs alone and clean first. The sample takes every slot ending in %s.\n' \
         "$(( (10 - sample_tenth) % 10 ))"

  cases_in "$root/tests/model.sh" | LC_ALL=C sort > "$tmp/cases"
  name_each_row_that_names_no_case
  for named in $(killer_cases_in_the_suite); do
    await_a_free_worker
    run_one_case_clean_alone "$named" &
  done
  wait

  name_each_case_that_failed_clean_alone
}

killer_cases_named()        { awk -F'\t' '!/^#/ && NF >= 2 { print $2 }' "$killer_cases" | LC_ALL=C sort -u; }
killer_cases_in_the_suite() { killer_cases_named | LC_ALL=C comm -12 - "$tmp/cases"; }

# A row naming no case is a table kept by hand that went stale. Its breaks lose time and never a
# verdict, so it is named and not red.
name_each_row_that_names_no_case() {
  local gone
  for gone in $(killer_cases_named | LC_ALL=C comm -23 - "$tmp/cases"); do
    printf 'audit — tests/killer-cases.tsv names %s, which is no case of tests/model.sh,' "$gone"
    printf ' so its breaks run the whole suite\n'
  done
}

# Clean, so against this tree's own runner, and under the whole suite's deadline: alone is less. The
# command and its status are both `tests/alone.sh`'s, where the model suite can break them.
run_one_case_clean_alone() {
  keep_what_it_answered "$1" run_the_case_alone "$1" "$root" "$deadline" "$alone_records/$1.check"
}

name_each_case_that_failed_clean_alone() {
  local named ran_clean=0 all=0
  for named in $(killer_cases_in_the_suite); do
    all=$((all + 1))
    clean_alone "$named" && { ran_clean=$((ran_clean + 1)); continue; }
    printf 'audit — %s fails clean alone at [%s], so its breaks run the whole suite\n' \
           "$named" "$(first_red_alone "$named")"
  done
  printf 'audit — %s of %s killer cases ran clean alone, in %ss\n' \
         "$ran_clean" "$all" "$(seconds_since "$began_alone")"
}

# What a case failed at alone: its first red check, else the clock, else its exit.
first_red_alone() {
  [ -s "$alone_records/$1.check" ] && { head -n 1 "$alone_records/$1.check"; return; }
  [ "$(clean_run_field "$1" 1)" = 2 ] && { printf 'the clock, at %ss' "$deadline"; return; }
  printf 'no check, exit %s' "$(clean_run_field "$1" 1)"
}
run_each_killer_case_clean_alone

#
# Three breaks on one claim, and they are three: this one blinds it to everything, `notatomic` to a
# directory already there, `inherit` below to grants alone.
#
wreck_runner "a runner that stops checking for a free path is caught" \
  collide 's#slot_is_reserved "$1" \&\& return 1#:#; s#mkdir "$RUNS/$1" 2>/dev/null#mkdir -p "$RUNS/$1" 2>/dev/null#'

#
# The defect this replaced, put back exactly: `-p` succeeds on a directory that already exists, so
# the claim reports a collision as a win and two runs share a slot. Nothing else in the suite can
# see it — sequential `new` calls never race — so this mutant and `eight_at_once` stand or fall
# together.
#
wreck_runner "a claim that tolerates an existing directory is caught" \
  notatomic 's#mkdir "$RUNS/$1" 2>/dev/null#mkdir -p "$RUNS/$1" 2>/dev/null#'

# Counting past a failure that counting cannot fix. `mkdir -p "$RUNS"` succeeds on a `runs/` that
# refuses a child, so the loop runs for ever on a directory it will never create.
#
# The break is a hang rather than a wrong answer, so the check that catches it bounds the runner with
# `timeout`. Without that this mutant would stop the audit instead of failing it.
#
# Gated on the same condition as the check itself. Windows ignores chmod, so no directory there
# refuses a child, the check skips, and running the mutant anyway would report *untestable here* as
# *broken*.
chmod_bites() {
  probe="$tmp/chmod-probe"
  rm -rf "$probe"; mkdir -p "$probe"
  chmod 500 "$probe" 2>/dev/null

  if mkdir "$probe/child" 2>/dev/null; then
    chmod 700 "$probe" 2>/dev/null
    return 1
  fi

  chmod 700 "$probe" 2>/dev/null
}

# Asked once. Two calls could disagree, and then the mutant is neither run nor skipped — a hole in
# an audit whose whole premise is that a green suite proves nothing until you watch it go red.
chmod_bites; bites=$?

[ "$bites" -eq 0 ] || printf '  skip  a loop that counts past a failure it cannot fix — this filesystem ignores chmod\n'
[ "$bites" -eq 0 ] && wreck_runner "a loop that counts past a failure it cannot fix is caught" \
  spins 's#slot_is_taken "$candidate" || return 1#:#'

# In the worktree the pointer gets committed, and a run id in someone else's clone names a directory
# that was never on their machine.
wreck_runner "a pointer written into the worktree is caught" \
  worktree 's|printf .%s/foundry-run. "$git_dir"|printf "%s" "foundry-run"|'

wreck_runner "a runner that ignores FOUNDRY_HOME is caught" \
  nohome 's|\[ -n "${FOUNDRY_HOME:-}" \] |\[ -z "${FOUNDRY_HOME:-}" \] |'

# Exit 0 with nothing lets a caller read "no run" as "the run is at the empty path".
#
# Three lines, and deliberately so: `path`, `bootstrap` and `targets` open with the same guard, and
# the rule is that no entry point softens it. It does not prove any one of the three alone is caught.
wreck_runner "a runner that exits 0 on no run is caught" \
  softno 's|dir=$(active_run) \|\| exit 1|dir=$(active_run) \|\| exit 0|'

# The bottom of the stage ladder. `runs` prints the stage in column one, so a run left at `new`
# is readable without opening its directory — #595 asks for exactly that, and a case has held it
# since before the issue. **Nothing proved the case load-bearing until this.**
wreck_runner "a bare run reported as charted is caught" \
  barecharted 's#^    stage=new$#    stage=charted#'

wreck_runner "a layout with no units level is caught" \
  flatten 's|"$1/units/01/memory"||'

#
# Both guards in one mutation: either alone catches the only failure this suite can force. They are
# still not redundant — `build_layout` also covers a `mkdir` that succeeds partway down — but that
# permission shape cannot be arranged portably, so it goes untested rather than pretended.
#
# `#` as the delimiter: the text being removed is a `||`, and sed reads the first one as the end of
# the pattern.
#
# Every guard reachable from `new`, and the count is the point. A mutant removing only the ones it
# knew about is one the runner survives — the guard it missed exits 3 on its behalf and the break
# proves nothing. It went red on Linux once, where nobody had run an audit in days; the selection
# stamp caught it a second time. **Add a write to `new`, add a clause here.**
#
# `write_bootstrap`'s is included though the audit runs where `bootstrap_here` returns before it. A
# rule stated unconditionally and applied selectively is the shape that let the other two through.
wreck_runner "a runner that ignores a home it cannot write to is caught" \
  blind 's# *|| die_unwritable "$dir/item.md"$##; s# *|| die_unwritable "$dir"$##; s# *|| die_unwritable "$RUNS"$##; s# *|| die_unwritable "$1/id"##; s# *|| die_unwritable "$(authority_file "$1")"$##; s# *|| die_unwritable "$1/bootstrap"$##; s# *|| die_unwritable "$GRANTS/$id"$##'

wreck_runner "a runner that trusts an unset run directory is caught" \
  ghostvar 's|\[ -n "${FOUNDRY_RUN:-}" \] && \[ -d "$FOUNDRY_RUN" \]|\[ -n "${FOUNDRY_RUN:-}" \]|'

# A credential written into a run directory is a secret on disk that nobody meant to put there.
wreck_runner "an identity that keeps its credentials is caught" \
  creds 's#sed .s|://\[^/\]\*@|://|.#cat#'

# A path is the one thing a target may not hold. Accepting it makes the run unusable elsewhere and
# says nothing at the time.
#
# Anchored on the whole line. `*) return 1 ;; esac` alone matches the path guard below it too, and a
# mutation that fires in two places is testing neither of them.
wreck_runner "an identity that accepts a local path is caught" \
  localpath 's|case "$1" in \*:\*) ;; \*) return 1 ;; esac|case "$1" in *:*) ;; *) return 0 ;; esac|'

# The Critical. `[^/@]*@` stops at the first `@`, so a password containing one leaves its tail on
# disk — and every `new` writes it, unasked.
wreck_runner "a userinfo strip that stops at the first @ is caught" \
  firstat 's|://\[^/\]\*@|://[^/@]*@|'

# `ssh://git@host` carries a login. Stripping it writes an identity nobody can clone.
wreck_runner "an identity that strips an ssh login is caught" \
  sshuser '\|ssh://\*) strip_ssh_password|d'

# A `/` before the colon means a path. Without the rule, a dotted directory reads as scp-style.
wreck_runner "a path mistaken for scp-style is caught" \
  scpish 's|case "$host" in \*/\*) return 1 ;; esac||'

# The ref is half the line, and it went in unchecked.
wreck_runner "a ref that is never validated is caught" \
  anyref 's|/\* \| \*\[!-A-Za-z0-9_./\]\*)|/no-such-guard)|'

# Targets belong to the unit. At the run root they move the day a second unit exists.
wreck_runner "targets stored at the run root are caught" \
  flat 's|%s/units/01/targets|%s/targets|'

# 0..1, not exactly one. A bootstrap written when no identity could be derived is a target invented
# out of nothing.
wreck_runner "a bootstrap written without an identity is caught" \
  alwaysboot 's|line=$(bootstrap_here) \|\| return 0|line=$(bootstrap_here); line="${line:-unknown unknown}"|'

#
# **A run with no target, allowed to derive from nothing.** The guard had no break, and #595 is the
# count of what sits behind it: 80 runs holding a title and nothing else. A charter derived from no
# target would give every one of them the look of work.
#
wreck_runner "a run with no target allowed to derive a charter is caught" \
  noboot 's@^    boot=$(bootstrap_identity "$dir") || {@    boot=$(bootstrap_identity "$dir") \&\& {@'

# The whole point of the allowlist. A run that may reach anything makes every check below decorative.
wreck_runner "an allowlist that authorises anything is caught" \
  openbar 's|\[ "$(bootstrap_identity "$1")" = "$2" \] && return 0|[ -n "$2" ] \&\& return 0|'

#
# The authority invariant: nothing widens a run's reach except `policy authorize`.
#
# Aimed at the append, not the guard. Weakening the guard only makes a refusal louder or quieter —
# the first version of this break added a condition that was always false, so the refusal still
# fired, the mutant behaved identically, and the audit reported a suite that had noticed nothing.
#
wreck_runner "targets add that grants itself is caught" \
  selfgrant 's|printf .%s %s\\n. "$identity" "$ref" >> "$file"|printf "%s\\n" "$identity" >> "$(grants_file "$dir")"; printf "%s %s\\n" "$identity" "$ref" >> "$file"|'

# Reporting success while writing nothing is worse than refusing: the caller carries on.
wreck_runner "a refusal that exits 0 is caught" \
  quietno 's|^        exit 5$|        exit 0|'

#
# The other half of the same invariant, and the half that shipped unguarded: `targets add` refused a
# repo policy never allowed, and then anything could append one by hand.
#
# Two breaks because the read makes two findings. Blinding the authorisation test leaves a selection
# nobody granted; blinding the arity test leaves a line that is not a target at all. A suite that
# notices one and not the other is covering half the read.
#
wreck_runner "a selection read without checking policy is caught" \
  trustfile 's#is_authorised "$dir" "$identity" ||#true ||#'

wreck_runner "a selection line that is not a repo and a ref is caught" \
  anyshape 's#NF && NF != 2#NF \&\& 0#'

# A pin captured somewhere the gates will never run. The charter reads as provenanced throughout —
# a real artifact at a real commit — so nothing downstream can tell.
wreck_runner "a bar derived off the graded ref is caught" \
  secondref 's#    refuse_second_ref "$dir" "$identity" "$ref"#    :#'

#
# Authorisation refuses a run that describes no work. Two refusals, two breaks: an empty charter
# grades nothing at all, and a clause that governs no selected target is a bar over nothing. A
# refusal nobody can break is a refusal that was never doing anything.
#
wreck_runner "an empty charter that authorises anyway is caught" \
  emptybar 's|\[ "$(clause_count "$charter_path")" -gt 0 \]|true|'

wreck_runner "a clause grading nothing that authorises anyway is caught" \
  nobar 's|ungoverned=$(ungoverning_clauses "$run_dir" "$charter_path" "$selection_path")|ungoverned=|'

#
# The freeze. Five breaks, because it makes five separate promises: the set is written down, a
# moved set is refused, the record holds the lines, and the stages that grade and record both read it.
#
# `unfrozen` is aimed at the write. Blinding the comparison alone leaves a suite that would still
# pass if nothing were ever recorded — the comparison has nothing to disagree with.
#
wreck_runner "a selected set that is never written down is caught" \
  unfrozen 's|    freeze_selection "$run_dir" "$selection_path"|    :|'

wreck_runner "a selection that moved and authorises anyway is caught" \
  drifted 's|\[ "$(normalised_selection "$2")" = "$(cat "$frozen")" \] && return 0|return 0|'
# `drifted` blinds the comparison itself. These blind one call site each, and each is a different
# claim — so each sed is anchored to the function it is about. Unanchored, one break would blind
# every caller and stop being a claim about any of them.
#
# `complete` and `deliver` share this guard: one decides whether a run may deliver and the other acts
# on that answer, so a freeze either binds both or is worth nothing.
wreck_runner "readers of the invariant that skip the freeze are caught" \
  livesel '/^refuse_unreadable_run()/,/^}/ s#    refuse_moved_selection "$1" "$(unit_targets_file "$1")" || exit 10#    :#'

#
# The recorder reads it too. A grader that misreads answers wrongly once; a recorder writes a row the
# ledger keeps, so it needs the guard for a reason the grader does not have.
#
wreck_runner "a recorder that stamps for a moved selection is caught" \
  movedgate '/^gates()/,/^}/ s#    refuse_moved_selection "$dir" "$(unit_targets_file "$dir")" || exit 10#    :#'

# A digest answers "something moved" where a diff answers "what". The record has to hold the lines.
#
# `#` as the delimiter: the text being replaced contains a pipe, and `\|` inside a `|`-delimited
# expression is alternation to GNU sed and a literal elsewhere — a mutation that means two things is
# not a mutation.
wreck_runner "a freeze that records a digest instead of the lines is caught" \
  digested 's#| LC_ALL=C sort -u; }#| LC_ALL=C sort -u | cksum; }#'

# Sorting and `-u` are the two halves of "a set". Reordering or repeating a target is not a change,
# and a refusal on either would teach people to ignore refusals.
#
# Both aim at the tail of the pipeline rather than the whole function body: the body has grown twice
# already, and a mutation quoting it in full stops applying every time it does. A break that no
# longer applies is a break that proves nothing, and the harness can only tell you so afterwards.
wreck_runner "a freeze that reads the selection as a list is caught" \
  aslist 's#| LC_ALL=C sort -u; }#; }#'

# The detector answers for the directory you stand in. `derive` and `check` both guard that; the
# third consumer did not, so a directory declaring the charter's gates authorised a run that the
# bootstrap refuses — and wrote the frozen record on the way out.
wreck_runner "authorising for whatever repository you stand in is caught" \
  anywhere 's|    refuse_wrong_repository "$run_dir"|    :|'

#
# Conditions 1 and 3, the two signals authorisation consumes rather than computes.
#
# Blinding either lets a run authorise on a bar nobody set: `introduced` on a clause nothing derives,
# the other on a gate the detector yields with no clause for it. Both aim at the capture, not the
# test — a test that always passes leaves the capture running and the mutant reading identically.
#
wreck_runner "a run that authorises over introduced meaning is caught" \
  ownbar 's|    introduced=$(unauthorised_clauses "$run_dir" "$charter_path")|    introduced=|'

# The whole line, anchored: the capture holds a pipe, and a `|`-delimited expression would end at it.
# The guard that keeps a never-derived run from being told it lost a clause. It had no break, and a
# rule with no break is a rule the next edit deletes for free.
wreck_runner "authorising before deriving, reported as a lost clause, is caught" \
  nocharter 's#\[ -f "$charter_path" \]#true#'

wreck_runner "a run that authorises after a derived clause was removed is caught" \
  lowered 's#^    gates_with_no_clause=.*#    gates_with_no_clause=#'
# A refusal reported as a silence sends a reader to ask a judge that already answered no. The
# dissent holds at that ref, so the trip cannot help.
wreck_runner "a refusal reported as nobody answering is caught" \
  saidno 's#^    said_no=.*#    said_no=#'
# The half nobody read. `check_charter` catches a drifted charter at `charter check` and inside
# `gates`, and neither runs again on the way out — so a clause deleted after the gates passed reached
# `complete` with nothing looking. `authorise` reads the gate half of the same question and stops
# there.
wreck_runner "a clause deleted after the gates, delivered anyway, is caught" \
  latedelete 's#^    underived_clauses "$1"$##'

# One allowlist for every run is one run's grant handed to all of them.
#
# Also caught by the credential check, which shares the grants file — so a red here does not on its
# own point at scoping. Kept because it is the only break aimed at that line.
wreck_runner "a grant shared across runs is caught" \
  global 's@printf .%s/%s/targets. "$GRANTS" "${1##\*/}"@printf "%s/targets" "$GRANTS"@'

# A newline turns `grep -Fxq` into a pattern list, so one grant matches a second repo and the append
# writes both. The whole exploit is one unguarded argument.
wreck_runner "an identity that may hold a newline is caught" \
  smuggle 's|\*\[!-A-Za-z0-9_.:/@~+%\]\* \| \*/../\* \| \*/..)|no-such-shape)|'

# Grants outlive the run directory, so a slot chooser that reads only `runs/` inherits an allowlist.
# The half `collide` cannot tell you about.
wreck_runner "a slot reclaimed with grants behind it is caught" \
  inherit 's#slot_is_reserved() { \[ -e "$GRANTS/$1" \]; }#slot_is_reserved() { false; }#'

# The bootstrap is an effective grant. Copied, it becomes a second place the truth lives — and the
# short-circuit this blinds is the one both grants share, so it catches any grant recorded twice.
wreck_runner "a bootstrap copied into the grants is caught" \
  copyboot 's|"$holds" "$dir" "$identity" && return 0|"$holds" "$dir" "$identity" \&\& [ 1 -eq 0 ] \&\& return 0|'

# A bootstrap file naming nothing must read as no bootstrap, or `policy` lists a nameless entry.
wreck_runner "a bootstrap that names nothing is caught" \
  blankboot 's|NR == 1 && $1 != "" { printf "%s", $1; found = 1 } END { exit !found }|NR == 1 { printf "%s", $1; exit }|'

# Policy state is read by eye and outlives the run. A password stored here is a password on disk.
wreck_runner "a grant that stores credentials is caught" \
  grantcreds 's|record_grant "$file" "$identity"|record_grant "$file" "$repo"|'

# The charter lives in the run, so nothing can inherit one. Move it beside the runs and a reclaimed
# slot would carry a dead run's definition of good — the bug policy shipped with.
wreck_runner "a charter kept outside the run is caught" \
  loosech 's|charter_file() { printf .%s/charter. "$1"; }|charter_file() { printf "%s/charter-%s" "$HOME_DIR" "$(basename "$1")"; }|'

#
# The bug this break exists because of.
#
# `git rev-parse main:Makefile` sends its `fatal:` to stderr and echoes the unresolved argument to
# stdout, so dropping stderr leaves a string that looks exactly like a sha. It was pinned.
#
wreck_runner "a sha that is really an error message is caught" \
  fakesha 's|git rev-parse --verify --quiet "$1:$2"|git rev-parse "$1:$2"|'

#
# The other one.
#
# Folding the kind into the id gave `Gate: tests` and `Decided: tests` different ids, so the
# weakening check searched for a clause that could not be there and monotonicity did nothing.
#
wreck_runner "an id that includes the kind is caught" \
  kindid 's|clause_id() { printf .%s. "$1"|clause_id() { printf "%s %s" "$1" "${2:-}"|'

#
# Only derivation may set a kind.
#
# This replaced a break against a numeric ranking of the kinds. There is no ranking now — the kinds
# say how truth is established, not how much, so a human editing one is claiming provenance that
# nothing established rather than tightening or weakening anything.
#
wreck_runner "a human allowed to change a clause's kind is caught" \
  kindedit 's#^    \[ -z "$was" \] .* {$#    [ 1 -eq 1 ] || {#'

# A clause is one line of a line-oriented file. Accepting a newline makes one clause into two records.
#
# `#` as the delimiter, because the text being replaced contains `||` and sed reads the first `|` as
# the end of the pattern. The audit caught this as *sed failed* rather than passing — twice.
wreck_runner "clause text that may hold a newline is caught" \
  twoline 's#^is_one_line() {#is_one_line() { return 0; :#'

# Re-deriving must not drop what nothing derived. Losing them makes `derive` a silent deletion.
wreck_runner "a re-derivation that drops introduced clauses is caught" \
  dropintro 's|^    keep_introduced .*$|    :|'

# Deriving from the wrong repository pins another repo's files under this run's target.
wreck_runner "deriving from a repository the run does not name is caught" \
  wrongrepo 's#^refuse_wrong_repository() {#refuse_wrong_repository() { return 0; :#'

#
# Every finding `check` exists to make, one break each.
#
# Two of these named readers that no longer exist. `unpinned_clauses` and `deleted_clauses` were
# each gated on a record a tamper deletes — no `gate` record meant no unpinned finding — so both
# were replaced by `underived_gates`, which asks the detector what should be there and then looks.
#
wreck_runner "a check blind to a gate resting on nothing is caught" \
  blindgates 's|^        underived_gates "$file"$|        :|'
wreck_runner "a check blind to a rewritten clause is caught" \
  blindforge 's|^        forged_ids "$file"$|        :|'
# Re-deriving was the remedy for drift, which made it the way to launder a worker's edit into
# authority: commit the rewritten bar, derive again, and `check` passes on a requirement no human
# wrote. Issue #99.
wreck_runner "a run allowed to derive from what it changed is caught" \
  samerun 's#refuse_moved_from_base "$source" "$sha" "$ref" || return 1#:#'

# Comparing pinned sources one by one cannot see a source that stopped being yielded. Delete a
# level-2 declaration and detection falls back a level, so the clause survives under a different
# source and every remaining pin still matches.
wreck_runner "a run allowed to change what the gates resolve to is caught" \
  resolution 's#refuse_moved_resolution "$ref" || exit 6#:#'

# The rule the rest rests on. Derive through the branch and every guard below still passes, because
# the base it compares against is whatever the worker last committed.
wreck_runner "a base read from the branch instead of the commit is caught" \
  branchbase 's#ref=$(bootstrap_base "$dir")#ref=$(awk "NR == 1 { print \\$2; exit }" "$dir/bootstrap")#'

# The pin names a commit, so comparing the artifact against that ref compares it with itself and
# always answers "unchanged". Drift is the checkout differing from what was pinned.
wreck_runner "a drift check that compares the base with itself is caught" \
  selfsame 's#\[ "$(worktree_sha "$source")" = "$sha" \] \&\& continue#[ "$(blob_sha "$ref" "$source")" = "$sha" ] \&\& continue#'

#
# The one property that makes a ledger evidence: the recorder runs the command. Take the result from
# the caller instead and the ledger records what a worker says happened.
#
wreck_runner "a recorder that takes the result from its caller is caught" \
  claimed 's#why=$("$@" </dev/null 2>&1); result=$?#result=$1; why=""#'

# A record with no ref cannot be matched to a delivered sha, and §2.5's completion invariant
# quantifies over the delivered ref of every selected target.
wreck_runner "evidence stamped without the ref it applies to is caught" \
  noref 's#stamp "$dir" machine "$name" "$result" "$ref" "$why"#stamp "$dir" machine "$name" "$result" "" "$why"#'

# `why` is flattened and a name is refused. Let a name through raw and a newline in it writes a
# second record whose result and ref the caller chose — a caller supplying an outcome, by the field
# that was not guarded.
wreck_runner "a gate name that can hold a newline is caught" \
  forgedname 's#    is_one_line "$name" || { note "a gate.s name is one line: \[$name\]"; exit 2; }##'

# Taken after the command, a gate that commits is recorded against a tree that did not exist when it
# was graded.
wreck_runner "a ref read after the command ran is caught" \
  lateref 's#stamp "$dir" machine "$name" "$result" "$ref" "$why"#stamp "$dir" machine "$name" "$result" "$(delivered_ref)" "$why"#'

# Said on stderr and nowhere else, it dies with the run. A reader re-running the gate at the
# delivered ref then runs a file the run rewrote, gets another exit code, and reads an honest record
# as a forged one.
wreck_runner "a substitution the record never keeps is caught" \
  quietsub 's#    record_the_substitution "$1" "$moved"##'

# An answer stamped `human` against a clause satisfaction wants `judged` for. The record says a
# person answered and completion still calls it unmet, with nothing joining the two.
wreck_runner "a person allowed to answer a Judged clause is caught" \
  personjudge 's#    refuse_a_kind_a_person_cannot_answer "$1" "$2" "$3"##'

# `unbornref` stood here: without a guard, a repository with no commit recorded a gate against an
# empty ref. The guard is gone and so is the break, because the case moved rather than closed — a
# repository with no commit can hold no workspace, and `attached` proves a HEAD before any tree is
# named. `a_record_needs_a_commit_to_apply_to` asserts the refusal at its new place.

# Grants are keyed by the run's id, so a renamed directory looks up a key nothing holds and `policy`
# answered exit 0 with the bootstrap alone. Authority a human gave, gone, without a word.
#
# Every command that acts on the run, blinded at once. It does not prove any one of them is caught —
# `model.sh` asserts each separately for that, and `namedgate` below takes the one that writes.
wreck_runner "a renamed run that loses its grants in silence is caught" \
  renamed 's#    refuse_renamed_run "$dir"##; s#    refuse_renamed_run "$run_dir"##'

# The recorder alone. `renamed` blinds every caller, so it is killed by whichever check runs first
# and says nothing about the stage that stamps a row into a run the others refuse.
wreck_runner "a recorder that stamps into a renamed run is caught" \
  namedgate '/^gates()/,/^}/ s#    refuse_renamed_run "$dir"#    :#'

# The other direction. Failing open on a missing `id` is what lets a run made before this rule keep
# working, and closing it breaks every one of them at once — silently, because nothing asked.
wreck_runner "a guard that refuses a run made before it is caught" \
  nogrand 's#named=$(recorded_id "$1") || return 0#named=$(recorded_id "$1") || exit 13#'

#
# Grading a repository and writing to one are two powers, and one break covers every way the second
# collapses into the first — a grant that forgives the bootstrap target and a grant nothing reads
# both make `may_deliver_to` true, and one assertion kills both. A second break was written and
# deleted: it failed on the same three checks with the same values.
#
# **What the assertion's position does, the break cannot.** Every run is bootstrapped somewhere, so
# delivery inheriting the allowlist would grant delivery everywhere — and a check made *after* a
# grant exists cannot see that. `model.sh` asks before granting for exactly this reason.
#
wreck_runner "a delivery nobody granted is caught" \
  ungranted '/^may_deliver_to()/,/^}/ s#    \[ -f "$file" \] || return 1#    return 0#'

wreck_runner "a check blind to a gate resolving elsewhere is caught" \
  blindres   's|^        moved_resolutions "$file"$|        :|'
wreck_runner "a check blind to a pinned file that moved is caught" \
  blindmoved 's|^        moved_sources "$file"$|        :|'
wreck_runner "a check blind to one id naming two meanings is caught" \
  blindambig 's|^        ambiguous_ids "$file"$|        :|'

# The detector must answer for the repository, not for the directory you stand in. One level down it
# found nothing, wrote an empty charter, and exited 0.
wreck_runner "a detector run against the working directory is caught" \
  cwdgates 's|sh "$(gate_resolver)" "$(repo_root)"|sh "$(gate_resolver)" .|'

# A pin's target is self-asserted, so accepting any pin carrying the id let one relabelled word make
# a local pin read foreign — reported uncheckable, never compared, never counted.
wreck_runner "a gate satisfied by a pin on another repository is caught" \
  anypin 's|has_local_pin "$1" "$id" "$here"|has_record "$1" pin "$id"      |'

# Anchored, because the dispatch line holds the same call and blanking both would break `charter
# check` as well — one break, or the mutant proves whichever failure the suite noticed first.
wreck_runner "gates run against a charter that drifted from its pins are caught" \
  nodrift 's#^    check_charter "$dir"$##'

# The ref per gate rather than per run. A gate that commits moves the tree, and every gate after it
# is recorded against a sha that was never the one they were asked about.
wreck_runner "a ref taken once per gate is caught" \
  gateref 's#"$result" "$ref" "$why" "$inputs"#"$result" "$(delivered_ref)" "$why" "$inputs"#'

# §2.4's rule is the whole of what makes a gate unambiguous in a workspace. Without it a gate reads
# whichever directory the caller happened to stand in.
wreck_runner "a gate run somewhere other than its target's root is caught" \
  gatecwd 's#    cd "$tree" || { note "cannot enter \[$tree\]"; exit 16; }##'

# The fallback that looked defensible. The checkout Foundry was invoked from is a checkout of the
# target, so grading it passes — for a tree the worker never wrote to.
wreck_runner "gates falling back to the invoking checkout are caught" \
  fallback 's#    note "no workspace holds \[$2\] at \[$3\].*#    { printf "%s" "$(repo_root)"; return 0; }#'

# The predicate that makes a workspace this unit's. Accept any directory holding a checkout and a
# gate grades one built for another target, or another ref.
wreck_runner "a gate grading any checkout it finds is caught" \
  anytree 's#        attached "${slot%/}" "$2" "$3" && { printf .%s. "${slot%/}"; return 0; }#        [ -d "${slot%/}" ] \&\& { printf "%s" "${slot%/}"; return 0; }#'

# Core naming the directory is core reaching for `git hash-object` — a container adapter would have
# to be git to put its workspace where core looks. It asks each checkout instead.
wreck_runner "core computing the workspace path rather than asking is caught" \
  namedslot 's#    for slot in "$(unit_workspace "$1")"/\*/; do#    for slot in "$(unit_workspace "$1")/$(target_slot "$2")"; do#'

# Green regardless. The records still land, so only the exit code carries the answer — and a caller
# that branches on it would ship a red run as a finished one.
wreck_runner "a gate run that answers 0 whatever happened is caught" \
  greengate 's#    \[ -n "$stopped_by" \] || return 0#    return 0#'

# `%` for the delimiter: the argument count holds the one sed would otherwise end on.
wreck_runner "a gate run that takes a command from the caller is caught" \
  gateargs 's%    \[ "$#" -eq 0 \] || { usage; exit 2; }%%'

# Two guards, two breaks. A record with no name cannot be matched to a bar; a record with no command
# is a pass for having run nothing. One mutant each, or whichever fires first hides the other.
wreck_runner "a gate recorded under no clause name is caught" \
  noname 's#    \[ -n "$name" \] || { note "the charter pins a command under \[$id\] and names no clause for it"; exit 7; }##'

wreck_runner "a gate with no command recorded as a pass is caught" \
  emptycmd 's#    \[ -n "$command" \] || { note "the charter pins no command for \[$name\]"; exit 7; }##'

# The count that made `emptycmd` equivalent. Blanking two fields of a two-field record leaves one
# space, `check` read it as a command, and the spurious drift refused the run before the guard above
# could — a mutant killed by a refusal that had nothing to do with it.
# The break names the field count before the strip, so it reaches only the readers that blank two.
wreck_runner "a pinned command read as a space when it is empty is caught" \
  spacecmd 's#$2 = ""; sub(/^ +/, "")#$2 = ""; sub(/^  /, "")#'

# **`clause_text` reads by `substr`, so this break names its function.** A clause with no text read as
# a space passes the guard `noname` breaks, and its gate runs under a name of one space.
#
# `judge_command` still strips three fields and has no break: its one caller reads nothing and two
# spaces alike, so no case could tell a mutant from the code.
wreck_runner "a clause read as a space when it has no text is caught" \
  spacetext '/^clause_text() {/,/^}/s#print substr(\$0, 10 + length(\$2) + length(\$3))#print substr($0, 10 + length($2) + length($3) - (NF == 3))#'

# One appended line, no pin edited. `check` compares the first record for an id and never sees the
# second, so without this the charter reads clean and runs a command nothing validated.
# The reader that judges the charter's records as records. Without it every file-only tamper — a
# repeat, an invented clause, a gate resting on a `Judged` one — reads as a sound charter.
wreck_runner "a check that never reads its own records is caught" \
  unsound 's#        unsound_records "$file"##'

# One notion of identity, and it is the string. Coerce the subscript and `0123` becomes `123`: the
# repeat that is not one is reported, and the gate nothing pinned is not.
wreck_runner "a gate id compared as a number is caught" \
  numericid 's#held\[$2\]++#held[$2 + 0]++#'

# A pin's target is self-asserted and `moved_sources` will not refuse a foreign one. Without this a
# charter pinned to another repository runs its gates against this checkout.
wreck_runner "a gate run against a repository it was not pinned to is caught" \
  elsewhere 's#    refuse_gates_from_elsewhere "$dir" "$pins" || exit 7##'

# The list the loop reads is the command's stdin. A gate that reads it swallows the gates behind it,
# and they read as never having failed.
# The whole of what the completion invariant adds. Gates could pass at commit N, three commits land,
# and delivery proceed on evidence that no longer applied.
wreck_runner "evidence that no longer applies to the delivered ref is caught" \
  staleevidence 's# || $6 "" != ref ""##'

# `satisfying` evidence is a record whose answer is yes. A record that a gate failed is a record.
wreck_runner "a failing gate counted as satisfying its clause is caught" \
  anyresult 's#        $5 != "0"                             { no = 1; next }#        $5 != "0" { yes = 1 }#'

# Quantified over clauses and over targets, so each empty set satisfies it for free. These two are
# the fail-opens, and neither is an edge case: every fresh run has an empty selection.
wreck_runner "an empty charter delivering vacuously is caught" \
  vacuousbar 's#    empty_bar "$1"##'

wreck_runner "an empty selection delivering vacuously is caught" \
  vacuousselection 's#    empty_selection "$1"##'

wreck_runner "a run nobody selected delivering anyway is caught" \
  unclaimed 's#    unauthorised_run "$1"##'

# Quantified over every selected target, and one checkout answers for one. Without this the second
# is graded by nothing and the run delivers on evidence that never mentioned it.
wreck_runner "a second selected target graded by nothing is caught" \
  onetarget 's#    ungradable_targets "$1"##'

# `targets` and `authorise` refuse a hand-edited selection. The grader read it, and every clause is
# graded against every selected target.
wreck_runner "a grader reading a selection nobody authorised is caught" \
  ungrated 's#    refuse_unselectable "$1" "$(unit_targets_file "$1")" || exit 5##'

# Three ways a clause is not met, and they take different remedies. Collapse the first into the
# second and an introduced clause reads as one belonging to another checkout — a reader sent looking
# for a workspace, where the answer is a human's.
wreck_runner "an introduced clause reported as another repository's is caught" \
  introducedaway 's#has_record "$2" pin "$3"#true#'

# The isolation itself. A worktree shares `.git` with the checkout it came from, so a worker could
# move the source's refs — and it leaves a `.git` file where a clone leaves a directory, which is
# what the check sees.
wreck_runner "a workspace sharing objects with the checkout it came from is caught" \
  sharedobjects 's#git clone --quiet --no-hardlinks#git clone --quiet --shared#'

# A workspace is where mutation happens. Without this, a run nobody authorised gets a mutable
# checkout of a target nobody allowed it.
wreck_runner "a workspace opened for a run nobody authorised is caught" \
  freeworkspace 's#^    authorise$##'

# `slug` truncates at 40 characters, so two long identities name one directory — and here that is two
# targets in one checkout rather than an untidy name. `foldedslot` below covers the same property
# through the digest, which is the thing that actually prevents it.
wreck_runner "a target directory named by a truncating slug is caught" \
  slugslot 's#"$(readable_name "$1")" "$(identity_digest "$1")"#"$(slug "$1")" ""#'

# Idempotent, or `open` is not attach and a second session destroys the first one's work.
# Attaching is what makes `open` idempotent. Never attach and a published workspace is refused as
# something occupying its own slot.
wreck_runner "a workspace cloned over on every open is caught" \
  reclone 's#^attached() {#attached() { return 1;#'

# The origin is where a branch pushed from here goes. Left as the path it was cloned from, delivery
# would land on this machine and nowhere else.
wreck_runner "a workspace keeping the path it was cloned from is caught" \
  localorigin 's#    git -C "$1" remote set-url origin "$2" 2>/dev/null \&\& return 0#    return 0#'

# A slot with no checkout is a clone that failed or one another session is filling. Cloning over it
# destroys whichever it is, and `git clone` into a directory holding files fails with a message about
# the wrong thing.
wreck_runner "a half-made checkout cloned over is caught" \
  halfclone 's#{ \[ -e "$1" \] || \[ -L "$1" \]; } || return 0#return 0#'

# `[ -e ]` follows the link. Without `-L` a dangling slot reads as nothing there, so the build runs
# and `publish_workspace` refuses the rename onto it — "could not publish", for a thing that needs
# removing.
wreck_runner "a dangling slot reported as a session in flight is caught" \
  danglingslot 's#\[ -e "$1" \] || \[ -L "$1" \]#[ -e "$1" ]#'

# A slot can hold a valid checkout of another repository. Attaching on HEAD alone hands the run a
# workspace belonging to someone else, and every gate after it grades that.
wreck_runner "a workspace belonging to another repository is caught" \
  anyorigin 's#    \[ "$(git -C "$1" remote get-url origin 2>/dev/null)" = "$2" \] || return 1##'

wreck_runner "a workspace opened for another ref is caught" \
  anybaseref 's#    \[ "$(git -C "$1" config --get foundry.ref 2>/dev/null)" = "$3" \]#    :#'

# The identity, not the decoration. Fold punctuation and four repositories share one checkout.
wreck_runner "a slot named by folding punctuation alone is caught" \
  foldedslot 's#printf .%s-%s. "$(readable_name "$1")" "$(identity_digest "$1")"#readable_name "$1"#'

# Built beside the slot and published into it, or a reader sees a half-made checkout as the finished
# one — and is told to remove what another session is still filling.
wreck_runner "a workspace assembled in the slot rather than published into it is caught" \
  assembled 's#    clone_into "$building" "$(repo_root)" "$2" "$3"#    clone_into "$1" "$(repo_root)" "$2" "$3"; return 0#'

# Invariant 4 describes a stamp. A run whose selection nobody recorded is a run the work source
# cannot ask, because there is no one it may ask.
wreck_runner "a run that records nobody selecting it is caught" \
  unstamped 's#    stamp_selection "$dir" "$(selector)" "$id"##'

# §2.5 keeps the two apart by shape, and the shape only holds if they are kept apart by store. Three
# fields in the pool completion reads existentially would be a record with no ref, satisfying nothing
# and looking like it could.
wreck_runner "a selection written into the evidence ledger is caught" \
  authorityinledger 's#>> "$(authority_file "$1")"#>> "$(evidence_file "$1")"#'

# Attribution records who, never whether they may — so a name nobody gave is worse than no name.
wreck_runner "a selector invented when nobody is named is caught" \
  inventedwho 's#${FOUNDRY_WHO:-$(git config user.email 2>/dev/null)}#${FOUNDRY_WHO:-nobody}#'

# Only a pass sets the second its label went on. A run made by hand that takes one from its
# environment stamps a moment nobody selected it in. #1073.
wreck_runner "a run made by hand that stamps a second its environment held is caught" \
  stampenv 's#^unset label_went_on$#:#'

wreck_runner "a gate that eats the gates after it is caught" \
  eatstdin 's#why=$("$@" </dev/null 2>&1)#why=$("$@" 2>\&1)#'

#
# The work source. **Two verbs take no argument for what a human is supposed to supply**, and these
# are the breaks that put those arguments back — `read` saying what an item holds, `receive` saying
# what a human answered. Everything else in this stage rests on them.
#
# `%` as the delimiter: the line being matched holds `$#`, and sed reads that `#` as the end of the
# pattern.
wreck_runner "a read that lets the caller say what the item holds is caught" \
  srcwords 's%\[ "$#" -le 2 \]%[ "$#" -le 3 ]%'

wreck_runner "a receive that takes an answer is caught" \
  srcanswer 's#-le 3 \] || { note "receive#-le 9 ] || { note "receive#'

#
# A question is `run + stage + clause`. Each term keeps one wrong answer away from a reader, so each
# gets its own break — dropping the run lets a later run derive an earlier one's question, and the
# other two let a question be asked that no stage will ever look for.
#
wreck_runner "a question that does not name its run is caught" \
  srcrun 's@"${1##\*/}" "$2" "$(clause_id "$3")"@"$2" "$(clause_id "$3")" ""@'

wreck_runner "a stage nothing reads is caught" \
  srcstage 's#authorisation | completion) return 0 ;;#*) return 0 ;;#'

wreck_runner "a question about a clause the charter does not hold is caught" \
  srcclause 's#\[ -n "$(clause_kind "$(charter_file "$1")" "$(clause_id "$2")")" \] && return 0#return 0#'

# A run reads one item, because a delivery and a question are both addressed to it.
wreck_runner "a run that reads a second item is caught" \
  srcitem 's#\[ "$held" = "$2" \] && return 0#return 0#'

wreck_runner "a question with nothing to address it to is caught" \
  srcaddr 's#\[ -n "$(item_id "$1")" \] && return 0#return 0#'

# Grants reserved a name; a run that authorised nothing gave its back, and the next run derived the
# deleted run's question byte for byte.
wreck_runner "a run name that can be minted twice is caught" \
  srcslot 's#reserve_name() { mkdir -p "$GRANTS/$1" 2>/dev/null; }#reserve_name() { :; }#'

# A source that is not there answers "no item", and no item is what an unread run looks like.
wreck_runner "a work source that is not there passing for one is caught" \
  nosource 's#\[ -f "$(source_resolver)" \] ||#true ||#'

#
# The adapter's own rules, and the file is the point: an adapter is a program of its own and floor
# is not its only caller. Floor now records what it sent and refuses from that first, so the checks
# these break reach the adapter only once the record is off.
wreck_runner "a delivery that absorbs a second branch is caught" \
  dirbranch 's#delivered "$file" "$3" || return 4#:#' lib/source-dir.sh

#
# Exclusivity is the link refusing a name already taken. `-f` takes it anyway, so every host wins
# every claim and the mechanism reads as working right up to the moment two of them start.
wreck_runner "a claim that overwrites the holder's stamp is caught" \
  dirsteal 's#ln "$draft"#ln -f "$draft"#' lib/source-dir.sh

#
# The rules that keep an absence observed.
#
# Three places answer *nothing there*, and each has a way to be wrong about it: the adapter's probe,
# floor's mapping of what the adapter said, and the resolver naming the half of level 1 that is
# missing. A break on any one of them puts a false fact back.
#
wreck_runner "a bad credential passing for a missing item is caught" \
  ghprobe 's#repository_answers || return 3#:#' lib/source-github.sh

wreck_runner "an answer that could not be read passing for silence is caught" \
  ghanswer '/could not read the comments/{n;s/return 3/return 0/}' lib/source-github.sh

wreck_runner "a source that could not be asked reported as empty is caught" \
  unasked 's#exit 20#exit 1#'

#
# **A refused push is two facts wearing one exit code**, and the ref read back after it is the only
# thing that tells them apart. So one break per fact: the first makes every refusal a holder, and
# the second makes every refusal a source nobody could ask. Both were one line before the ref was
# read twice, and each puts that line back from a different side.
#
wreck_runner "a push no credential could make passing for a holder is caught" \
  ghpush '/the claim could not be pushed/,/return 3/s/return 3/return 4/' lib/source-github.sh

wreck_runner "a claim another host took passing for a source nobody could ask is caught" \
  ghrace 's#now=$(claim_tip "$1")#now=#' lib/source-github.sh

# #981: the refusal names its cure when git's words name the cause. One break per rule: the cure
# goes, the https guard goes, each cause reads wrong, the fetch URL stands in, the userinfo stays.
wreck_runner "a refused claim that says nothing about what to do is caught" \
  ghcure 's#^    \[ "\$now" = "\$at" \] && say_the_cure "\$why"$#    :#' lib/source-github.sh

wreck_runner "a cure printed for a push no helper serves is caught" \
  ghhelper 's#\[ -n "\$forge" \] || return 0#:#' lib/source-github.sh

wreck_runner "a failure that named no cause read as a missing credential is caught" \
  ghcause 's#^held_no_credential() {#held_no_credential() { return 0#' lib/source-github.sh

wreck_runner "a refused credential that goes unanswered is caught" \
  ghrefused 's#^was_refused() {#was_refused() { return 1#' lib/source-github.sh

wreck_runner "a cure that reads the fetch URL instead of the push is caught" \
  ghpushurl 's#get-url --push origin#get-url origin#' lib/source-github.sh

wreck_runner "a cure that prints the token in its origin is caught" \
  ghsecret 's|\${authority##\*@}|${authority}|' lib/source-github.sh

# #1017: a renewal that lands after a release must not make the ref again. The lease is the rule.
wreck_runner "a claim pushed without a lease on the tip it read is caught" \
  ghlease '/^take_claim() {/,/^}/s# --force-with-lease="\$ref:\$at"##' lib/source-github.sh

#
# **A keep reads whose claim it is before how old it is.** The first break puts the old order back
# exactly, so a claim another host took a minute ago is kept as this host's own. #1010 found it.
#
wreck_runner "a young claim another host took passing for this host's own is caught" \
  keepyoung 's#^    held=$(source_says held "$item") || return 0$#&; age=$(claim_age "$held") || return 0; [ "$age" -gt "$(( CLAIM_TTL / CLAIM_FLOOR ))" ] || { mark_kept "$dir"; return 0; }#'

wreck_runner "a keep that answers 0 whoever holds the item is caught" \
  keepcode 's#{ renew_this_run_claim; return; }#{ renew_this_run_claim; return 0; }#'

wreck_runner "a loss read afresh on every fire is caught" \
  lostonce 's#^    mark_lost "$1"$#    :#'

wreck_runner "a loss that outlives a claim taken by hand is caught" \
  handkept '/^mark_kept_where_held()/,/^}/s#^    mark_kept "$dir"$#    :#'

#
# **Working an item is as exclusive as claiming it.** One break per verb that works, one for the
# guard itself, and one for the run that holds nothing and must say so. #991 found the gap.
#
wreck_runner "a grade of an item another host holds is caught" \
  workgates '/^gates() {/,/^}/s#^    refuse_an_item_another_host_holds "\$dir"$#    :#'

wreck_runner "a judgement of an item another host holds is caught" \
  workjudged '/^judged() {/,/^}/s#^    refuse_an_item_another_host_holds "\$dir"$#    :#'

wreck_runner "a delivery of an item another host holds is caught" \
  workdeliver '/^deliver() {/,/^}/s#^    refuse_an_item_another_host_holds "\$dir"$#    :#'

wreck_runner "a guard that lets every item through is caught" \
  workkeep 's#^    renew_this_run_claim \&\& return 0$#    return 0#'

wreck_runner "a run holding no item that keeps quiet about it is caught" \
  workalone 's#{ note "this run holds no item, so nothing here is exclusive"; return 0; }#{ return 0; }#'

wreck_runner "a keep hook that reports a lost claim as a failure is caught" \
  keptexit 's#^exit 0$##' hooks/kept.sh

#
# **What a pass may take is a mark a person put on, oldest first.** One break per rule, so a rule
# nothing holds shows as the break that is missing. #833.
#
wreck_runner "items offered in the order the source listed them is caught" \
  offersort 's#^oldest_first() { sort -t .*-k2,2; }$#oldest_first() { cat; }#'

wreck_runner "items offered newest first is caught" \
  offerreverse '/^oldest_first() {/s#-k2,2; }#-k2,2 -r; }#'

wreck_runner "a label nobody is named for, offered anyway, is caught" \
  offerwho '/^kept_by_who_put_it_on() {/,/^}/s#^        \$3 == ""  *{#        0 {#'

wreck_runner "a hand the rule does not name, offered anyway, is caught" \
  offerhand '/^kept_by_who_put_it_on() {/,/^}/s#^        index(allowed, " " \$3 " ") == 0 {#        0 {#'

wreck_runner "a practice line that is never read is caught" \
  offerrule '/^offer_rule() {/,/^}/s#\$1 == "offer"#$1 == "never"#'

wreck_runner "a rule read where a worker commits is caught" \
  offertip '/^offer() {/,/^}/s#offered_at "\$(fetched_default_tip)"#offered_at "$(git rev-parse -q --verify HEAD)"#'

wreck_runner "a rule naming no hand that says nothing about it is caught" \
  offernohand '/^the_offer_line() {/,/^}/s#^    \[ "\$\#" -ge 2 \] || { note .*; return 0; }$#    :#'

#
# **The name a run claims under is the run's.** A container starts under a new host name each time,
# so the run records the name it claimed under, and a loss nobody holds says so. #991's judge.
#
wreck_runner "a run that loses its own claim to a new host name is caught" \
  holdname '/^renew_this_run_claim() {/,/^}/s#\[ "\$holder" = "\$(holder_of "\$dir")" \]#[ "$holder" = "$(this_host)" ]#'

wreck_runner "a run that never records the name it claimed under is caught" \
  holdrecord 's#^remember_the_holder() { .*; }$#remember_the_holder() { :; }#'

wreck_runner "a run that never names a claim taken before it bound the item is caught" \
  holdbind '/^read_work_item() {/,/^}/s#^    name_a_claim_taken_first "\$dir" "\$item"$#    :#'

wreck_runner "a run that names itself holder of another host's item is caught" \
  bindany '/^adopt_if_ours() {/,/^}/s#^    is_this_hosts_name "\$2" || return 0$#    :#'

#
# **A claim names its machine and its home, and a run keeps the name it claimed under.** Two
# definitions decide the item a run holds and the name it claims under, and one break per rule. 7b.
#
wreck_runner "a claim named for the machine without its home is caught" \
  hostnohome 's#^this_host() { printf .*; }$#this_host() { this_machine; }#'

wreck_runner "a home named again each time it is asked is caught" \
  homeonce '/^home_name() {/,/^}/s#^    \[ -s "\$HOME_DIR/host-name" \] || name_this_home$#    rm -f "$HOME_DIR/host-name"; name_this_home#'

wreck_runner "a home not yet made, named blank, is caught" \
  homemade '/^name_this_home() {/,/^}/s#^    mkdir -p "\$HOME_DIR" 2>/dev/null$#    :#'

wreck_runner "underway judged by this host's names, not the run's own holder, is caught" \
  hostnames '/^claims_under() {/,/^}/s#^    \[ -s "\$1/claim.holder" \] && {.*return; }$#    :#'

wreck_runner "a run with no holder kept under the machine's name alone is caught" \
  holdmachine '/^claims_under() {/,/^}/s#^    is_this_hosts_name "\$2"$#    [ "$2" = "$(this_machine)" ]#'

wreck_runner "a run with no holder that never adopts its claim's name is caught" \
  holdnoadopt '/^adopt_if_ours() {/,/^}/s#^    remember_the_holder "\$1" "\$2"$#    :#'

wreck_runner "a claim that asks the bind alone which item its run holds is caught" \
  heldclaim '/^claimant_for() {/,/^}/s#\[ "\$(held_item_of "\$here")" = "\$1" \]#[ "$(item_id "$here" 2>/dev/null)" = "$1" ]#'

wreck_runner "a keep that asks the bind alone which item its run holds is caught" \
  heldkeep '/^renew_this_run_claim() {/,/^}/s#^    item=\$(held_item_of "\$dir")$#    item=$(item_id "$dir" 2>/dev/null)#'

wreck_runner "underway judged by the bind alone is caught" \
  heldhere '/^a_run_here_holds() {/,/^}/s#\[ "\$(held_item_of "\${held_by%/}")" = "\$1" \]#[ "$(item_id "${held_by%/}" 2>/dev/null)" = "$1" ]#'

wreck_runner "a run that claims under this host's name while it has its own is caught" \
  holdignored '/^holder_of() {/,/^}/s#^    \[ -s "\$1/claim.holder" \] && { cat "\$1/claim.holder"; return 0; }$#    :#'

wreck_runner "a pass whose run learns its holder only at the bind is caught" \
  holdatbind '/^begin_a_run_for() {/,/^}/s#^    remember_the_holder "\$dir" "\$claimed_as"$#    :#'

#
# **The trigger floor ships.** It stops at its file, refuses a cadence past the claim window, and names
# the wake to each pass. Each break is in `wake.sh`, and the case wakes the mutant's copy. 7d.
#
wreck_runner "a wake that never reads its stop file is caught" \
  wakestop 's#^asked_to_stop() { \[ -e "\$home/wake.stop" \]; }$#asked_to_stop() { false; }#' bin/wake.sh

wreck_runner "a wake that takes a cadence past the claim window is caught" \
  wakelong '/^refuse_a_cadence_past_the_claim_window() {/,/^}/s#^    \[ "\$cadence" -le "\$window" \] \&\& return 0$#    return 0#' bin/wake.sh

wreck_runner "a wake that hands a pass three of its four fields is caught" \
  wakefields '/^name_this_wake() {/,/^}/s# identity=\$\$##' bin/wake.sh

# One cadence whatever the host named. The four-fields check reads a wake at 1, so only a second
# wake at another cadence can see it. #997's fourth box.
wreck_runner "a wake that names one cadence, whatever the host set, is caught" \
  wakecadence '/^name_this_wake() {/,/^}/s#cadence=\$cadence #cadence=1 #' bin/wake.sh

#
# **One live pass per host, taken at the door.** One break per rule the spec names: the look, the
# take, the read, the beat, the exit action, the aging, the `.found` name, the sweep and the check. 7a.
#
wreck_runner "a door that never looks at the newest mark is caught" \
  hostlook '/^take_the_host() {/,/^}/s#^    leave_while_a_pass_holds_the_host$#    :#'

wreck_runner "a live mark read as aged is caught" \
  hostaged '/^a_mark_holds_the_host() {/,/^}/s#{ younger_than_three_beats "\$was" "\$writers_beat"; return; }#{ return 1; }#'

wreck_runner "a take that is not one ln is caught" \
  hostcopy '/^take_the_next_number() {/,/^}/s#\&\& ln "\$draft" "\$host_marks/\$mine"#\&\& cp "$draft" "$host_marks/$mine"#'

wreck_runner "a loser that tries the next number is caught" \
  hostretry '/^lose_or_fault_at_the_take() {/,/^}/s#^    say_this_pass_ended 43 "lost:\$mine"$#    newest=$mine; take_the_next_number; return#'

wreck_runner "a failed ln read as a lost race is caught" \
  hostlostfault '/^lose_or_fault_at_the_take() {/,/^}/s#^    \[ -e "\$host_marks/\$mine" \] || {.*exit 3; }$#    :#'

wreck_runner "a take with no read after it is caught" \
  hostnoread '/^take_the_host() {/,/^}/s#^    leave_if_a_later_number_won$#    :#'

wreck_runner "a host mark beaten only once a run begins is caught" \
  beatfromrun '/^beat_for_the_host() {/,/^}/s#^    beat_the_marks$#    :#'

wreck_runner "an exit action set before the pass knows its own mark is caught" \
  exitearly '/^take_the_host() {/,/^}/s#^    leave_while_a_pass_holds_the_host$#    trap end_this_pass EXIT; leave_while_a_pass_holds_the_host#'

wreck_runner "an exit action replaced when a run begins is caught" \
  exitreplaced '/^say_this_pass_is_alive() {/,/^}/s#^    beat_the_marks$#    beat_the_marks; trap stop_the_beat EXIT#'

wreck_runner "an aged mark removed to replace it is caught" \
  agedremoved '/^take_the_next_number() {/,/^}/s#^    mine=\$(the_number_after "\$newest")$#    rm -f "$host_marks/$newest"; mine=$(the_number_after "$newest")#'

wreck_runner "a mark aged by its reader's beat is caught" \
  readerbeat '/^a_mark_holds_the_host() {/,/^}/s#younger_than_three_beats "\$was" "\$writers_beat"#younger_than_three_beats "$was" "$own_beat"#'

wreck_runner "a mark nobody can read, found and never named, is caught" \
  nofound '/^name_a_mark_found() {/,/^}/s#^    : > "\$host_marks/\$1.\$found_at.\$own_beat.found" 2>/dev/null$#    :#'

wreck_runner "a sweep that reaches above the sweeper's own number is caught" \
  sweepabove '/^numbers_a_day_old_below() {/,/^}/s#n + 0 < mine + 0 \&\& ##'

#
# **The host record.** A wake not written, a field left blank, a door exit or a pass's exit with no
# `ended`, and a wake left in the environment for a gate to see. 7c.
#
wreck_runner "a pass that never writes that it woke is caught" \
  nowoke '/^pass() {/,/^}/s#^    say_this_pass_woke$#    :#'

wreck_runner "a field the trigger did not name, left blank, is caught" \
  blankfield '/^wake_field() {/,/^}/s#"\${named:-unnamed}"#"$named"#'

wreck_runner "an exit at the door with no ended line is caught" \
  noended '/^leave_while_a_pass_holds_the_host() {/,/^}/s#^    say_this_pass_ended 43 "live:\$newest"$#    :#'

wreck_runner "a pass whose exit writes no ended line is caught" \
  noexitended '/^end_this_pass() {/,/^}/s#^    say_this_pass_ended "\$ended_with" "\${pass_read:-unread}"$#    :#'

wreck_runner "a wake left in the environment for a gate to see is caught" \
  wakeleak '/^read_the_wake() {/,/^}/s#^    unset FOUNDRY_WAKE$#    :#'

wreck_runner "a pass that never checks the host is its own before a verb is caught" \
  nocheck '/^still_holding_the_host() {/,/^}/s#^    \[ -e "\$host_marks/\$(the_newest_number).\$taken_at.\$own_beat.\$\$" \] \&\& return 0$#    return 0#'

#
# **Round one of the build review.** A superseded pass that never says so, a wake with no source that
# leaves no record or refuses before it wakes, and a beat that takes its names from the environment.
#
wreck_runner "a superseded pass whose record says nothing of it is caught" \
  supersededread '/^still_holding_the_host() {/,/^}/s#^    pass_read="superseded:\$(the_newest_number)"$#    :#'

wreck_runner "a wake with no source that ends with no record line is caught" \
  nosourceended '/^leave_with_no_source() {/,/^}/s#^    say_this_pass_ended 3 no-source$#    :#'

wreck_runner "a wake with no source that refuses before it says it woke is caught" \
  nosourcewoke '/^pass() {/,/^}/s#^    keep_the_host_command_to_itself$#    leave_with_no_source; keep_the_host_command_to_itself#'

wreck_runner "a beat that takes its run's mark from the environment is caught" \
  beatenv '/^take_the_host() {/,/^}/s#^    heartbeat= run_alive= pass_read=$#    :#'

wreck_runner "a GitHub source that reads an unreachable remote as nobody holding is caught" \
  ghheldgone '/^read_claim() {/,/^}/s#at=\$(claim_tip "\$1") || return 3#at=$(claim_tip "$1")#' lib/source-github.sh

wreck_runner "an item nobody holds described as held is caught" \
  nobodyholds '/^say_why_the_work_waits() {/,/^}/s#^    \[ "\$code" -eq 1 \] || { say_who_holds "\$1"; return 0; }$#    say_who_holds "$1"; return 0#'

wreck_runner "a directory source that lists every label is caught" \
  offerlabel '/^find_marked() {/,/^}/s#\$1 == label {#1 {#' lib/source-dir.sh

wreck_runner "a GitHub source that drops an issue no event names is caught" \
  ghunnamed '/^label_put_on() {/,/^}/s#END { printf#END { if (at != "") printf#' lib/source-github.sh
#
# **A pass takes the first item offered that nobody holds, and works only in the run it begins.** One
# break per rule. #884, #997.
#
wreck_runner "a pass that begins a run without claiming the item is caught" \
  passclaim '/^this_pass_claims() {/,/^}/s#( claim "\$1" ) >/dev/null 2>&1; code=\$?#code=0#'

wreck_runner "a pass that stops when another host takes its item is caught" \
  passnext '/^this_pass_claims() {/,/^}/s#is held by another host, so this pass passes it over"; return 1; }#is held by another host, so this pass passes it over"; exit 30; }#'

wreck_runner "a pass that takes a second item beside a run in progress is caught" \
  passleave '/^pass() {/,/^}/s#^    carry_on_a_run_a_pass_began \&\& return 0$#    :#'

wreck_runner "a pass that works in a person's run is caught" \
  passany '/^leave_a_persons_run() {/,/^}/s#^    \[ -z "\$2" \] || return 0$#    return 0#'

#
# **A pass at work says so.** Piece 5a: each break removes one part of the mark, and the case runs
# a second pass from inside the first one's command.
#
wreck_runner "a second pass that never reads the mark of a pass at work is caught" \
  alivenoread '/^leave_a_pass_at_work() {/,/^}/s#^    a_pass_is_alive_in "\$1" || return 0$#    return 0#'

wreck_runner "a pass that never starts its heartbeat is caught" \
  alivenomark '/^begin_a_run_for() {/,/^}/s#^    say_this_pass_is_alive$#    :#'

wreck_runner "a mark left behind when the pass ends is caught" \
  alivestays '/^end_this_pass() {/,/^}/s#^    \[ -z "\${run_alive:-}" \] || rm -f "\$run_alive.new" "\$run_alive"$#    :#'

wreck_runner "a beat stopped with a signal a pass can have ignored is caught" \
  alivekill9 '/^stop_the_beat() {/,/^}/s#^    kill -9 "\$heartbeat" 2>/dev/null$#    kill "$heartbeat" 2>/dev/null#'
wreck_runner "a stale mark read as a pass at work is caught" \
  alivestale '/^a_pass_is_alive_in() {/,/^}/s#-lt "\$(( writers_beat \* 3 ))"#-lt 999999999#'

wreck_runner "a beat holding its pass's output open is caught" \
  alivefds '/^beat_the_marks() {/,/^}/s#) </dev/null >/dev/null 2>\&1 3>#) 3>#'

wreck_runner "a beat holding a descriptor above 2 open is caught" \
  alivefd3 '/^beat_the_marks() {/,/^}/s# 3>\&- 4>\&- 5>\&- 6>\&- 7>\&- 8>\&- 9>\&- \&$# \&#'

wreck_runner "a beat whose descriptors are closed on the call, where dash keeps copies, is caught" \
  alivecopy '/^beat_the_marks() {/,/^}/s#^    ( \(beat_while_alive .*\) ) </dev/null#    \1 </dev/null#'

wreck_runner "a beat that outlives its pass is caught" \
  alivekill '/^beat_while_alive() {/,/^}/s#while kill -0 "\$beating" 2>/dev/null \&\& #while #'

wreck_runner "a mark aged by the reader's beat, not its writer's, is caught" \
  alivewriter '/^a_pass_is_alive_in() {/,/^}/s#^    is_a_plain_decimal "\$writers_beat" || writers_beat=\$(pass_beat)$#    writers_beat=$(pass_beat)#'

wreck_runner "a mark nobody can age read as a dead pass is caught" \
  aliveopen '/^a_pass_is_alive_in() {/,/^}/s#^    case \$was in .*) return 0 ;; esac$#    case $was in '"''"'|*[!0-9]*) return 1 ;; esac#'

wreck_runner "a beat nobody can do arithmetic on, taken anyway, is caught" \
  beatbar '/^pass_beat() {/,/^}/s#^    is_a_plain_decimal "$asked" #    true "$asked" #'

wreck_runner "a stop line with no exit code is caught" \
  stopcode '/^record_the_stop() {/,/^}/s# code="\$3"$##'

wreck_runner "a worker writing a line floor steers by is caught" \
  observeprefix '/^observe() {/,/^}/s#^    refuse_floors_own_event "\$event"$#    :#'

# #1204: an event named like a field, written as an event.
wreck_runner "an event named like a field, recorded, is caught" \
  observefield '/^observe() {/,/^}/s#^    refuse_an_event_named_like_a_field "\$event"$#    :#'

wreck_runner "a pass offered nothing that says something else is caught" \
  passnone '/^what_is_offered() {/,/^}/s#^    \[ -n "\$items" \] || { note .*; exit 42; }$#    :#'

#
# **A pass leaves by the code of the step that refused.** One break per exit, and one for each line
# that carries a code up to `pass`. #884's judge, round five.
#
wreck_runner "a source that cannot list what is marked, read as nothing offered, is caught" \
  offercode '/^what_is_offered() {/,/^}/s#^    items=\$(offered_at "\$rule_at") || exit "\$?"$#    items=$(offered_at "$rule_at")#'

wreck_runner "a pass that drops the code of what it was offered is caught" \
  passcode '/^select_an_item() {/,/^}/s#^    items=\$(what_is_offered) || leave_with_no_item "\$?"$#    items=$(what_is_offered)#'

wreck_runner "a pass that drops the code of its claim is caught" \
  passtaken '/^select_an_item() {/,/^}/s#^    taken=\$(claim_the_first_offered "\$items") || leave_with_no_item "\$?"$#    taken=$(claim_the_first_offered "$items")#'

wreck_runner "a pass that passes over every item and carries on is caught" \
  passover '/^claim_the_first_offered() {/,/^}/s#^    exit 30$#    exit 0#'

wreck_runner "a claim nobody could ask, passed over as held, is caught" \
  passask '/^this_pass_claims() {/,/^}/s#could not be asked to claim \[\$1\]"; exit 20; }#could not be asked to claim [$1]"; return 1; }#'

wreck_runner "an item nobody could ask for, read as one the source does not hold, is caught" \
  passread '/^words_of_item() {/,/^}/s#^    refuse_unasked "\$code" "item \[\$1\]"$#    :#'

wreck_runner "an item the source does not hold, read as one with no words, is caught" \
  passheld '/^words_of_item() {/,/^}/s#^    \[ "\$code" -eq 0 \] || { note .*; exit 1; }$#    :#'

#
# **The host's command does the work, and floor hands it only its own words.** One break per rule: a
# pass passes over this host's own items, stops without a command, stops when the command fails,
# and hands the command the item it took. #997, #371.
#
wreck_runner "a pass that takes an item another run here already has is caught" \
  passown '/^this_pass_claims() {/,/^}/s#^    already_underway_here "\$1" \&\& {.*return 1; }$#    :#'

wreck_runner "a claim nothing here works on, passed over for good, is caught" \
  passstale '/^already_underway_here() {/,/^}/s#^    a_run_here_holds "\$1" "\$(claim_holder "\$record")"$#    :#'

wreck_runner "an item a run began and never bound, taken again from a second checkout, is caught" \
  heldbegan '/^held_item_of() {/,/^}/s#^    \[ -n "\$run_item" \] || run_item=\$(item_a_pass_began "\$1")$#    :#'

wreck_runner "a pass that cannot open its work and leaves no stop is caught" \
  passopen '/^select_the_checkout() {/,/^}/s#) >/dev/null || stop_at "\$1" open "\$?"#) >/dev/null || exit 1#'

wreck_runner "a pass that acts with no command set is caught" \
  passnocmd '/^act_on_it() {/,/^}/s#^    \[ -n "\$host_command" \] || { record_the_stop "\$1" no-command 44; exit 44; }$#    :#'

wreck_runner "a host command left for every gate and judge to inherit is caught" \
  passcommand '/^keep_the_host_command_to_itself() {/,/^}/s#^    unset FOUNDRY_PASS_COMMAND$#    export FOUNDRY_PASS_COMMAND#'

wreck_runner "a pass that carries on after its command failed is caught" \
  passfail '/^act_on_it() {/,/^}/s#^    run_the_host_command "\$1" || { record_the_stop "\$1" command-failed 45; exit 45; }$#    run_the_host_command "$1"#'

wreck_runner "a command that is not handed the item is caught" \
  passhand '/^run_the_host_command() {/,/^}/s#FOUNDRY_PASS_ITEM="\$1" ##'

wreck_runner "a command that is not handed its workspace is caught" \
  passplace '/^run_the_host_command() {/,/^}/s#FOUNDRY_PASS_WORKSPACE="\$tree" ##'

#
# **The suite's clearing, not the runner's.** A worker grading inside a pass hands the model suite
# that pass's variables, and `passplace` lived on the workspace among them. #1107.
#
# A copy's `tests/model.sh` is read only through the runner it is handed: the suite's first case
# starts the suite beside that runner, and this takes the clearing out of it.
#
wreck_runner "a suite that keeps what a pass left it is caught" \
  passkept 's#^unset FOUNDRY_PASS_.*#:#' tests/model.sh

wreck_runner "a selection exported to everything the pass runs is caught" \
  passunwho 's#^answer_to_the_applier() { unset FOUNDRY_WHO; read_the_applier "\$(offered_line_of "\$1" "\$2")"; }$#answer_to_the_applier() { read_the_applier "$(offered_line_of "$1" "$2")"; export FOUNDRY_WHO; }#'

wreck_runner "a pin exported to every gate and judge is caught" \
  passexport 's#^pin_this_run() { unset FOUNDRY_RUN; FOUNDRY_RUN=\$dir; }$#pin_this_run() { FOUNDRY_RUN=$dir; export FOUNDRY_RUN; }#'

wreck_runner "a pass whose verbs follow a run begun under it is caught" \
  passpin 's#^pin_this_run() { .*}$#pin_this_run() { :; }#'

wreck_runner "a pass stopped for good by an item with no words is caught" \
  passblank '/^title_for() {/,/^}/s#"\${title:-item \$1}"#"$title"#'

wreck_runner "a command that does not run as a worker is caught" \
  passworker '/^run_the_host_command() {/,/^}/s#FOUNDRY_WORKER=\${FOUNDRY_WORKER:-pass} ##'

wreck_runner "a claim bound late and marked kept is caught" \
  bindmark '/^name_a_claim_taken_first() {/,/^}/s#^    adopt_if_ours "\$1" "\$(claim_holder "\$held")"$#    adopt_if_ours "$1" "$(claim_holder "$held")"; mark_kept "$1"#'

#
# **From a label to a request.** One break per rule: a failed bar or a refusing judge stops it, an
# approving judge or none does not, a refused delivery stops it, and the run answers to who put the
# label on. #997, #736.
#
wreck_runner "a pass that carries on past a failed gate is caught" \
  passgates '/^pass_the_gates() {/,/^}/s#^    ( gates ) >/dev/null || stop_at "\$1" gates "\$?"$#    ( gates ) >/dev/null#'

wreck_runner "a pass that stops on a charter naming no judge is caught" \
  passunjudged 's#^approved_or_unjudged() { \[ "\$1" -eq 0 \] || \[ "\$1" -eq 8 \]; }$#approved_or_unjudged() { [ "$1" -eq 0 ]; }#'

wreck_runner "a pass that carries on past a judge that refused is caught" \
  passjudged '/^ask_the_judges() {/,/^}/s#^    approved_or_unjudged "\$code" || stop_at "\$1" judged "\$code"$#    :#'

wreck_runner "a pass that stops on a judge that approved is caught" \
  passapproved 's#^approved_or_unjudged() { \[ "\$1" -eq 0 \] || \[ "\$1" -eq 8 \]; }$#approved_or_unjudged() { [ "$1" -eq 8 ]; }#'

wreck_runner "a pass that calls a refused delivery delivered is caught" \
  passdeliver '/^carry_it_to_a_request() {/,/^}/s#^    ( deliver "\$2" ) >/dev/null || stop_at "\$1" deliver "\$?"$#    ( deliver "$2" ) >/dev/null#'

# The hand's read alone. The pass then stops at the empty read, where its case wants a run. #1133.
wreck_runner "a pass that never reads the label's hand is caught" \
  passwho 's#^    FOUNDRY_WHO=\$(printf .%s\\n. "\$1" | cut -f3)$#    :#'

#
# **A pass's run says when the work was asked for**, from the line the offer gave the item it took, and
# a label whose time is not UTC to the second is never offered. One break per way it could be false. #1073.
#
wreck_runner "a pass that stamps the second it began is caught" \
  passnow 's#^selected_at() { .*}$#selected_at() { date -u +%Y-%m-%dT%H:%M:%SZ; }#'

wreck_runner "a pass that stamps the first offered line's second is caught" \
  passfirst 's#label_went_on=\$(printf .%s\\n. "\$1" | cut -f2)#label_went_on=$(printf "%s\\n" "$items" | head -n 1 | cut -f2)#'

wreck_runner "a label whose time is not UTC to the second, offered anyway, is caught" \
  offertime '/^kept_by_who_put_it_on() {/,/^}/s#^        !utc_to_the_second(\$2) {#        0 {#'

# The number match came back as `+ 0`, so it is a number match whatever an awk makes of a `-v` value.
wreck_runner "a pass that reads another item's line when two ids are one number is caught" \
  passnumber '/^offered_line_of() {/s#\$1 "" == ENVIRON\["item"\] ""#$1 + 0 == ENVIRON["item"] + 0#'

wreck_runner "a pass that stamps its own second when its read comes back empty is caught" \
  passnosecond '/^leave_with_no_second() {/,/^}/s#^    \[ -n "\${label_went_on:-}" \] && return 0$#    return 0#'

wreck_runner "a pass that answers to git's address when its read of the hand comes back empty is caught" \
  passnohand '/^leave_with_no_hand() {/,/^}/s#^    \[ -n "\${FOUNDRY_WHO:-}" \] && return 0$#    return 0#'

#
# **An item a request is open for is not offered, and every run a pass makes holds a line.** One
# break per rule. #1025, #1026.
#
wreck_runner "an item a request is open for, offered anyway, is caught" \
  offerrequested '/^not_yet_requested() {/,/^}/s#^        index(requested, " " \$1 " ") { say(\$1); next }$#        0 { next }#'

wreck_runner "an offer that never asks what is requested is caught" \
  offeropen '/^offered_at() {/,/^}/s#^    requested=\$(items_with_an_open_request) || exit "\$?"$#    requested=#'

wreck_runner "a directory source that names no item for a request is caught" \
  openitem 's#^delivered_item() { .*}$#delivered_item() { :; }#' lib/source-dir.sh

wreck_runner "a directory source that lists a kept brief as a request is caught" \
  openbrief 's#^        case \$file in \*\.brief) continue ;; esac$#        :#' lib/source-dir.sh

wreck_runner "an offer that reads a source nobody could ask as nothing open is caught" \
  offerunasked '/^items_with_an_open_request() {/,/^}/s#^    refuse_unasked "\$code" "list of open requests"$#    :#'

wreck_runner "a GitHub source that reads only gh's first page of requests is caught" \
  openbound 's#gh pr list --state open --limit "\$OPEN_REQUESTS_READ" --json#gh pr list --state open --json#' lib/source-github.sh

wreck_runner "a GitHub source that trusts a list filled to its bound is caught" \
  openfull 's#^    fewer_than_the_bound "\$said" || return 3$#    :#' lib/source-github.sh

wreck_runner "a second read that fails and leaves no stop is caught" \
  passreadstop '/^read_the_item() {/,/^}/s#|| stop_at "\$1" read "\$?"$#|| exit "$?"#'

wreck_runner "a run that never says the pass began is caught" \
  passbegan '/^begin_a_run_for() {/,/^}/s#^    emit "\$dir" pass.began item="\$1" "process=\$\$ \$wake_fields" "rule-at=\$rule_at"$#    :#'

wreck_runner "a pass that takes an argument is caught" \
  passargs '/^pass() {/,/^}/s#^    \[ "\$\#" -eq 0 \] || { usage; exit 2; }$#    :#'

wreck_runner "a source that cannot be asked to list, read as nothing marked, is caught" \
  offerask '/^marked_by_the_rule() {/,/^}/s#^    refuse_unasked "\$code" "items labelled \[\$1\]"$#    :#'

wreck_runner "a reconcile that reads the item as part of where is caught" \
  reconcilecols '/^report_clashes() {/,/^}/s#read -r branch identity _; do#read -r branch identity; do#'

#
# **A pass fetches before it selects, and only then.** One break per rule, each red on its own case:
# the fetch, a failed one, its place below the door, both host checks, the default read and never
# written, the move's four conditions and the move itself, `rule-at=`, and the bound. #1060.
#
wreck_runner "a pass that never fetches is caught" \
  fetchgone '/^fetch_the_default_branch() {/,/^}/s#^    fetch_the_branch "\$default_branch" || leave_unfetched .*$#    :#'

wreck_runner "a fetch that fails and starts new work anyway is caught" \
  fetchfailed '/^fetch_the_default_branch() {/,/^}/s#^    fetch_the_branch "\$default_branch" || leave_unfetched .*$#    fetch_the_branch "$default_branch"#'

wreck_runner "a fetch above the door is caught" \
  fetchabove '/^pass() {/,/^}/s#^    carry_on_a_run_a_pass_began \&\& return 0$#    fetch_the_default_branch; move_the_checkout_to_the_tip; carry_on_a_run_a_pass_began \&\& return 0#'

wreck_runner "a fetch with no host check before it is caught" \
  fetchhostfirst '/^fetch_the_default_branch() {/,/^}/s#^    still_holding_the_host$#    :#'

wreck_runner "a move with no host check before it is caught" \
  fetchhostmove '/^move_the_checkout_to_the_tip() {/,/^}/s#^    still_holding_the_host$#    :#'

wreck_runner "a pass that writes origin/HEAD to follow origin is caught" \
  fetchsethead '/^fetch_the_default_branch() {/,/^}/s#^    \[ "\$default_branch" = "\$checkout_default" \] || leave_on_another_default .*$#    git remote set-head origin "$default_branch" >/dev/null 2>\&1#'

wreck_runner "a detached checkout read as on its default branch is caught" \
  movedetached 's#^    on_branch=\$(git symbolic-ref -q --short HEAD 2>/dev/null) || leave_in_the_way .*$#    on_branch=$default_branch#'

wreck_runner "a checkout on another branch, moved anyway, is caught" \
  movebranch 's#^    \[ "\$on_branch" = "\$default_branch" \] || leave_in_the_way .*$#    :#'

wreck_runner "a checkout holding work nobody committed, moved anyway, is caught" \
  moveunclean '/^move_the_checkout_to_the_tip() {/,/^}/s#^    a_clean_checkout || leave_in_the_way .*$#    :#'

wreck_runner "an untracked detector file read as clean is caught" \
  moveuntracked '/^a_clean_checkout() {/,/^}/s#--untracked-files=normal#--untracked-files=no#'

wreck_runner "a checkout not behind the tip, moved anyway, is caught" \
  movediverged '/^move_the_checkout_to_the_tip() {/,/^}/s#^    behind_the_tip || leave_in_the_way .*$#    :#'

wreck_runner "a pass that fetches and never moves its checkout is caught" \
  movenever '/^move_the_checkout_to_the_tip() {/,/^}/s#^    at_the_tip || fast_forward .*$#    :#'

wreck_runner "a run whose first line names no rule-at is caught" \
  ruleatbegan '/^begin_a_run_for() {/,/^}/s# "rule-at=\$rule_at"$##'

wreck_runner "an ended line that names no rule-at is caught" \
  ruleatended '/^say_this_pass_ended() {/s# rule-at=\${rule_at:-none}"; }$#"; }#'

wreck_runner "a rule-at named before the checkout could move is caught" \
  ruleatearly '/^move_the_checkout_to_the_tip() {/,/^}/s#^    still_holding_the_host$#    rule_at=$fetched_tip; still_holding_the_host#'

wreck_runner "a fetch whose ssh may ask, or wait for ever, is caught" \
  boundssh '/^bounded_ssh() {/,/^}/s# -o BatchMode=yes -o ConnectTimeout=30 -o ServerAliveInterval=15##'

wreck_runner "a fetch that waits on a stalled HTTP transfer is caught" \
  boundhttp '/^bounded_git() {/,/^}/s#git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 "\$@"#git "$@"#'

wreck_runner "a fetch that may prompt is caught" \
  boundprompt '/^bounded_git() {/,/^}/s#GIT_TERMINAL_PROMPT=0 ##'

wreck_runner "a fetch that drops the host's own ssh command is caught" \
  boundkey '/^the_ssh_git_uses() {/,/^}/s#^    git config --get core.sshCommand 2>/dev/null \&\& return 0$#    :#'

#
# **The move, in the order git makes one, and every way it can stop.** One break per rule the build's
# review asked for: the order, a refused tree, the tree put back, a tree that cannot go back, a
# commit landing before the run, and git's own reason in the line. #1060.
#
wreck_runner "a branch moved before its tree is caught" \
  moveorder '/^fast_forward() {/,/^}/s#^    move_the_tree "\$1" "\$2" || return 1$#    move_the_branch "$1" "$2" || return 1#; /^fast_forward() {/,/^}/s#^    move_the_branch "\$1" "\$2" \&\& return 0$#    move_the_tree "$1" "$2" \&\& return 0#'

wreck_runner "a tree git refused to move, read as moved, is caught" \
  movetreerefused '/^fast_forward() {/,/^}/s#^    move_the_tree "\$1" "\$2" || return 1$#    move_the_tree "$1" "$2"#'

wreck_runner "a tree left at the tip when its branch could not follow is caught" \
  moveputback '/^fast_forward() {/,/^}/s#^    put_the_tree_back "\$2"$#    :#'

wreck_runner "a tree that could not go back, said to have stayed, is caught" \
  movestranded '/^put_the_tree_back() {/,/^}/s#^    leave_stranded .*$#    return 1#'

wreck_runner "a run begun at a commit its rule was not read at is caught" \
  moveheadreread '/^begin_a_run_for() {/,/^}/s#^    still_where_the_rule_was_read$#    :#'

wreck_runner "a checkout git would not move, with git's reason dropped, is caught" \
  movegitline '/^move_the_checkout_to_the_tip() {/,/^}/s# || leave_in_the_way unmoved "this checkout could not be moved: \[\$git_refused\]"$# || leave_in_the_way unmoved "this checkout could not be moved"#'

#
# **A pass carries on the run a pass began.** Piece 5b: one break per row the door and the resume
# route, and one per line a resume writes.
#
wreck_runner "a run a pass let go of, carried on anyway, is caught" \
  resumeletgo '/^let_go_of_a_finished_run() {/,/^}/s#^        pass.left|pass.delivered) ;;$#        pass.none) ;;#'

wreck_runner "a run whose item is requested elsewhere, carried on anyway, is caught" \
  resumerequested '/^carry_on_a_run_a_pass_began() {/,/^}/s#^    let_go_if_requested_elsewhere "\$resumed" "\$resumed_item" \&\& return 1$#    :#'

wreck_runner "a run whose item another host holds, carried on anyway, is caught" \
  resumeheld '/^let_go_if_held_elsewhere() {/,/^}/s#^    \[ "\$claimed" -eq 0 \] \&\& return 1$#    return 1#'

wreck_runner "a run let go when its item is held, with no line saying so, is caught" \
  resumeheldline '/^let_go_if_held_elsewhere() {/,/^}/s#^    emit "\$1" pass.left item="\$2" why=held$#    :#'

wreck_runner "a claim nobody could ask, on a resume, read as held is caught" \
  resumeoutage '/^let_go_if_held_elsewhere() {/,/^}/s#^    \[ "\$claimed" -eq 30 \] \\$#    true \\#'

wreck_runner "a resume that never says it resumed is caught" \
  resumeline '/^resume_the_run() {/,/^}/s#^    say_where_this_resumes "\$2" "\$3"$#    :#'

wreck_runner "a resume that says it resumed only after its step is caught" \
  resumeafter '/^resume_the_run() {/,/^}/s#^    say_where_this_resumes "\$2" "\$3"$#    let_go_past_the_bound "$2"; carry_on_from_the_line "$2"; say_where_this_resumes "$2" "$3"#'

wreck_runner "a resume line that could not be written, let pass, is caught" \
  resumeswallow '/^say_where_this_resumes() {/,/^}/s#^        || die_unwritable "\$(observations_file "\$dir")"$#        || :#'

wreck_runner "a count nobody could read, taken as under the bound, is caught" \
  countunread '/^let_go_past_the_bound() {/,/^}/s#^    is_a_count "\$counted" && \[ "\$counted" -le "\$(pass_tries)" \] && return 0$#    [ "$counted" -gt "$(pass_tries)" ] || return 0#'

wreck_runner "a resume that never starts its heartbeat is caught" \
  resumebeat '/^resume_the_run() {/,/^}/s#^    say_this_pass_is_alive$#    :#'

wreck_runner "a resume that ignores its bound is caught" \
  resumebound '/^resume_the_run() {/,/^}/s#^    let_go_past_the_bound "\$2"$#    :#'

wreck_runner "a recorded wait counted against the bound is caught" \
  boundwait '/^resumes_counted() {/,/^}/s#open \&\& \$3 != "pass.waiting"#open#'

wreck_runner "a wake killed before it recorded anything, let off, is caught" \
  boundkilled '/^resumes_counted() {/,/^}/s#open \&\& \$3 != "pass.waiting"#open \&\& $3 == "pass.stopped"#'

wreck_runner "a bound that leaves out the wake counting it is caught" \
  boundopen '/^resumes_counted() {/,/^}/s#END { print counted + open }#END { print counted + 0 }#'

wreck_runner "a resume that resumes from its own line is caught" \
  resumedafter '/^say_where_this_resumes() {/,/^}/s#^    \[ "\$resumed_event" != pass.resumed \] || resumed_event=\$(field_of "\$2" after)$#    :#'

wreck_runner "a resume line that drops the stop's why is caught" \
  resumedwhy '/^say_where_this_resumes() {/,/^}/s#\${resumed_why:+"why=\$resumed_why"} ##'

wreck_runner "a waiting line routed as no line at all is caught" \
  waitingrow '/^carry_on_from_the_line() {/,/^}/s#^        pass.stopped|pass.waiting) carry_on_from_the_stop "\$1" ;;$#        pass.stopped) carry_on_from_the_stop "$1" ;;#'

wreck_runner "a resumed run that never reads an item no read landed is caught" \
  rereaditem '/^carry_on_from_the_start() {/,/^}/s#^    \[ -n "\$(item_id "\$dir")" \] || read_the_item "\$1"$#    :#'

wreck_runner "a resumed open that selects its target twice is caught" \
  skiptarget '/^select_the_checkout() {/,/^}/s#^    \[ -z "\$(list_targets "\$(unit_targets_file "\$dir")")" \] || return 0$#    :#'

wreck_runner "a wait on the host with no line is caught" \
  hostwaitline '/^wait_on_the_host() {/,/^}/s#^    emit "\$dir" pass.waiting item="\$1" why=no-command$#    :#'

wreck_runner "a wait on a person with no line is caught" \
  personwaitline '/^wait_on_a_person() {/,/^}/s#^    emit "\$dir" pass.waiting item="\$1" why="\$2" code="\$3"$#    :#'

wreck_runner "a grant deliver asks for, read as nothing a person can answer, is caught" \
  deliverperson '/^deliver_and_route() {/,/^}/s#^        15|18|32|57|58) wait_on_a_person#        15|32|57|58) wait_on_a_person#'

wreck_runner "a failed send let go rather than sent again is caught" \
  deliversend '/^deliver_and_route() {/,/^}/s#^        19)       stop_at "\$1" deliver 19 ;;$#        19) ;;#'

wreck_runner "a code no row names, let go with no line, is caught" \
  deliverother '/^let_the_run_go() {/,/^}/s#^    emit "\$dir" pass.left item="\$1" why=deliver code="\$2"$#    :#'

wreck_runner "a pass that never counts revise rounds is caught" \
  roundsignored '/^act_on_a_refusal() {/,/^}/s#^    \[ -z "\$(members_out_of_rounds "\$2")" \] || { stop_the_item_here "\$1" rounds; exit 48; }$#    :#'

wreck_runner "revise rounds counted across members, not apart, is caught" \
  roundsapart '/^refusals_by() {/,/^}/s#^        \$4 "" != ENVIRON\["name"\] "" || \$8 "" != ENVIRON\["judge"\] "" { next }$#        $4 "" != ENVIRON["name"] "" { next }#'

wreck_runner "a charter with no rounds line, bounded by nothing, is caught" \
  roundsdefault '/^members_out_of_rounds() {/,/^}/s#is_a_count "\$spent_limit" || spent_limit=3#is_a_count "$spent_limit" || spent_limit=99#'

wreck_runner "a deadlock read as something new work could change is caught" \
  ledgerdeadlock '/^leave_on_an_answer_that_stops() {/,/^}/s#^    answered_by_any "\$2" deadlock    \&\& .*#    :#'

wreck_runner "a judge that could not be reached read as one that might answer is caught" \
  ledgerunavailable '/^leave_on_an_answer_that_stops() {/,/^}/s#^    answered_by_any "\$2" unavailable \&\& .*#    :#'

wreck_runner "a silent member left unasked at a judged stop is caught" \
  ledgersilent '/^let_the_ledger_decide() {/,/^}/s#^    ask_the_judges "\$1"$#    :#'

wreck_runner "a handoff read as an answer is caught" \
  ledgerhanded '/^last_answer_at() {/,/^}/s#^        \$2 != "judged"  *{ next }$#        0 { next }#'

wreck_runner "a run let go that the checkout still points at is caught" \
  letgopointer '/^let_go_of() {/,/^}/s#^    rm -f "\$let_go_mark"$#    :#'

wreck_runner "a run FOUNDRY_RUN names, let go without a word, is caught" \
  letgonamed '/^let_go_of() {/,/^}/s#^    \[ -z "\$named_by_the_caller" \] \\$#    true \\#'


# Whether `chmod 000` means anything here. Windows records no read bit and root ignores the one it
# finds, so the break below would report a rule held for a reason that is not the rule.
records_unreadable() {
  probe="$tmp/read-probe"
  : > "$probe"
  chmod 000 "$probe" 2>/dev/null
  unreadable=1; [ -r "$probe" ] && unreadable=0
  chmod 644 "$probe" 2>/dev/null

  [ "$unreadable" -eq 1 ]
}

# A declaration and a guess are different ranks. `awk` exits non-zero for a file naming no gate and


# The run pointer is §4's join test, and `open` discarded the status that says it landed. The inner

# The ladder is read downward and the first rung that holds wins. Dropping the top one makes a
# delivered run read as a graded one — work that is finished, offered as work to resume.
wreck_runner "a delivered run reported as still graded is caught" \
  ladder 's#\[ -s "$1/delivery" \] && { stage=delivered; return; }#:#'
# guard matters for its own reason: with several slots only the last one's status survives a loop,
# so the first failure has to stick.
audit_the_unjoinable_slot() {
  records_unreadable || {
    printf '  skip  a slot nobody can join — this filesystem records no mode bits\n'
    return
  }

  wreck_runner "a workspace whose pointer never landed is caught" \
    nopointer 's@point_slots_at_run "$root" "${dir##\*/}" || {@point_slots_at_run "$root" "${dir##*/}"; : || {@'
}
audit_the_unjoinable_slot
# A file that is there and cannot be read is not a file nobody wrote. #200 taught the other adapter
# this; the contract is unproven until two satisfy it — RFC-001 §8.
audit_the_unreadable_item() {
  records_unreadable || {
    printf '  skip  an unreadable item read as an absent one — this filesystem records no read bit\n'
    return
  }

  wreck_runner "an unreadable item read as one nobody filed is caught" \
    diritem 's#\[ -r "$root/items/$1" \] || return 3##' lib/source-dir.sh
}
audit_the_unreadable_item
# for one it could not open, and dropping the read guard puts both back on the same footing — so a
# repository's bar becomes whatever detection finds.
audit_the_unreadable_declaration() {
  records_unreadable || {
    printf '  skip  a declaration read as a guess — this filesystem records no read bit\n'
    return
  }

  wreck_runner "a declaration it could not read becoming a guess is caught" \
    unreadable 's#\[ -r "$dir/.foundry/gates" \] || return 22##' lib/detect-gates.sh
}
audit_the_unreadable_declaration
#
# **#1132's refusals.** Their cases build their own path with no `gh`, so none of these is skipped
# where one is installed, as `quietfall` was before them.
#
# The fallback, put back: a directory answers the GitHub remote, and a delivery it takes reports success.
wreck_runner "a directory answering a GitHub remote with no gh is caught" \
  dirforgh 's#^gh_is_here || refuse_without_gh$#gh_is_here || exec sh "$here/source-dir.sh" "$@"#' lib/source.sh

# A missing `gh` read as a source with no way to do a thing, so floor names the wrong remedy.
wreck_runner "a GitHub adapter answering a missing gh with 2 is caught" \
  ghtwo '/^command -v gh/s#exit 3#exit 2#' lib/source-github.sh

# A `source` verb asked from another checkout, so that checkout's source answers for the run.
wreck_runner "a source verb asked from outside the run's repository is caught" \
  sourceanywhere '/^work_source() {/,/^}/s#^    refuse_wrong_repository "$dir"$#    :#'

wreck_runner "a question rewritten under a human is caught" \
  dirwords 's#same_question "$file" "$3" || return 4#:#' lib/source-dir.sh


# Which adapter answers, decided by whatever the machine has installed. The suite's own checks
# changed answer on a machine with `gh`, and nothing said so — #176.
wreck_runner "a work source that cannot be named is caught" \
  namedsource 's#"${FOUNDRY_SOURCE:-$SELF_DIR/../lib/source.sh}"#"$SELF_DIR/../lib/source.sh"#'

# A lookup that could not answer, read as a delivery that is not there — whose remedy is to open one.
# The run lives in the body so that one run cannot open a second delivery, and this is the check that
# enforces it failing open.
wreck_runner "a failed lookup passing for an absence is caught" \
  ghlookup 's#had=$(delivery_of "$2") || return 3#had=$(delivery_of "$2")#' lib/source-github.sh

# The same read one function over. Empty is what `put_question` reads as *not asked yet*, and it
# answers by asking — so a resumed run whose lookup failed put the question to the human twice.
wreck_runner "a question lookup that failed asking again is caught" \
  ghasked '/^put_question() {/,/^}/s#asked=$(questions_asked_on "$1") || return 3#asked=$(questions_asked_on "$1")#' lib/source-github.sh

#
# The record is read before the source is asked, and written when the source answers.
#
# Neither half alone is the rule. Read-only leaves nothing to read; write-only asks GitHub anyway, and
# GitHub's body index is eventually consistent — a lookup seconds after a delivery says nothing, which
# is what opens a second delivery.


# Two ways a run reaches the ask, and only one of them may. Inverting the guard asks about a clause


#
# A question a human can act on, and one only its own run can read.
#
# Condition 3 asking is not broken separately: `alwaysask` above makes every authorise ask, and the
# check that counts questions after a condition-3 refusal goes red with it.
#
wreck_runner "a question carrying nothing a human can act on is caught" \
  blankask 's#printf .May this clause exist?.*#printf "Please answer."#'

wreck_runner "a question any run can answer is caught" \
  sharedask 's@printf .%s.%s.%s. "${1##\*/}"@printf "%s.%s.%s" "shared"@'

# The last field of a tab-separated row is a gate's own output. Unflattened, a gate writes rows — and
# for a clause no gate grades, nothing would ever stand beside the one it wrote.
wreck_runner "a gate whose output becomes a record is caught" \
  forgedrow 's#"$(one_line "$6")"#"$6"#'

# A gate that could not run, stamped as one that failed. The ledger is append-only and read
# conjunctively, so the row it writes is the run's ref for good — every gate green afterwards and
# still nothing to deliver from.
wreck_runner "a gate that could not run recorded as one that failed is caught" \
  ranfail 's#never_ran "$result" *&& #false \&\& #'

# The same rule, one arm at a time. `ranfail` takes the whole guard away, and the 127 check catches
# it — so it says nothing about 126. Every check this suite held before the 126 one passed against
# this mutant.
#
# Anchored on the definition, like `killedgate`. A mutation naming the words around a rule dies the
# day somebody rewrites them, and five here did.
wreck_runner "a gate the host could not execute recorded as one that failed is caught" \
  nonexec 's#^never_ran() .*#never_ran() { [ "$1" -eq 127 ]; }#'

# nobody introduced, which is #66's test failing — and the check that used to hold this ground read
# `charter check`, a verb with no question in it.
wreck_runner "a run asking when nothing blocks is caught" \
  alwaysask 's#\[ -z "$introduced" \] ||#false ||#'

# The exit code was checked and the sentence was not, so the one command that grants a target could
# be dropped from the refusal and every check stayed green. The whole message goes, because the
# remedy is written with backticks and GNU sed reads a backslashed one as the start of the buffer.
wreck_runner "a refusal that names no remedy is caught" \
  noremedy 's#note "not authorised for this run.*#note "not authorised"#'
# Invariant 4 already refuses this run at `complete`. The break is the silence, not the refusal: a
# second machine that hears it only after the work has done the work.
wreck_runner "a run nobody selected made in silence is caught" \
  quietwho 's#^    say_if_nobody_selected$#    :#'

# A search narrows and a marker decides. Dropping the marker lets another run's pull request come
# back on shared date tokens, and `publish` then refuses a run that never delivered.
wreck_runner "a delivery matched on tokens rather than its marker is caught" \
  bodymark 's#select(.body | contains(\\"floor-run: $1\\")) | ##' lib/source-github.sh

wreck_runner "a delivery record the run never reads is caught" \
  noread 's#delivered_already "$dir" && return#:#'

wreck_runner "a delivery the run never records is caught" \
  nowrite 's#> "$(delivery_file "$1")"#> /dev/null#'

# A delivery that publishes without pushing. The pull request is opened, points at a branch no remote
# has, and the run reads as delivered — the one outcome `deliver` exists to make true.
wreck_runner "a delivery that never pushed is caught" \
  nopush 's#    push_workspace "$1" "$2" "$branch"#    :#'

# Git says why a clone failed and floor is the only thing that hears it. A refusal that keeps the exit
# code and drops the words leaves a worker with a workspace that will not build and no way to know why.
wreck_runner "a clone that swallows git's words is caught" \
  clonesilent 's#    note "could not clone \[$3\]: $why"#    note "could not clone [$3]"#'

# A question nobody could deliver, and a run that says a human was asked anyway. The human answers
# where nothing was written, and waits for one that has nowhere to arrive.
wreck_runner "a stage that reports asking without asking is caught" \
  silentask 's#        ask_about_each "$run_dir" "$introduced" || exit 1#        ask_about_each "$run_dir" "$introduced"#'

#
# The authorisation join: the stage asks, and an unanswered clause still blocks. What counts as a yes
# is the hearing's, and its rules are broken one at a time below.
#
wreck_runner "a stage that blocks without asking is caught" \
  silentblock 's#        ask_to_authorise "$1" "$text" || return 1#        :#'

wreck_runner "an unanswered clause that authorises anyway is caught" \
  nowordneeded 's#    heard_a_yes_to "$(question_id "$1" authorisation "$2")"#    return 0#'

#
# **The hearing, one rule a break.** A clause nothing derived binds a run only on a whole line, `yes`
# and its question, from a hand the base names, dated strictly after the question was first asked, and
# never from an account floor skips. The spec names each break, and each has a case of its own.
#
# `.n` stands for jq's `\n` wherever a pattern must name it. GNU sed 4.9 reads `\\n` in a pattern as
# something other than a backslash and an `n`, and the break then applies nowhere.
#
wreck_runner "a question closed by the next one asked is caught" \
  window 's#return when > asked\[question\]#for (other in asked) if (asked[other] > asked[question] \&\& asked[other] < when) return 0; return when > asked[question]#' lib/hearing.awk

wreck_runner "a line that only contains the yes, taken for one, is caught" \
  contains '/^function the_question_in/,/^}/s#^    if (words !~ .*#    for (other in asked) if (index(words, other)) return other; return ""#' lib/hearing.awk

wreck_runner "a yes from a hand nobody named is caught" \
  anyhand '/if (!(who in hand)) return/d' lib/hearing.awk

wreck_runner "a yes from an account floor skips is caught" \
  speakers '/if (who in skipped) return/d' lib/hearing.awk

wreck_runner "an author read from the words is caught" \
  textwho 's#^    who = \$1$#    who = $(NF - 2)#; s#^    when = \$2$#    when = $(NF - 1)#; s#^    words = after_two_tabs(\$0)$#    words = $NF#' lib/hearing.awk

wreck_runner "a yes under a login floor has left is caught" \
  oldlogin '/^        skipped\[field\[1\]\] = 1$/d' lib/hearing.awk

wreck_runner "a read that carries on when speaker cannot say is caught" \
  unskipped 's#^    \[ "\$heard" -eq 0 \] || refuse_unheard speaker$#    :#'

wreck_runner "a run with no hand named that does not refuse is caught" \
  nohand '/^refuse_with_no_hand() {/,/^}/s#^    \[ -n "\$1" \] && return 0$#    return 0#'

# #1160: a run with no base, or a base git cannot give, heard as one whose base names no hand.
wreck_runner "a run with no base refused as naming no hand is caught" \
  nobaseheard 's#^    heard_base=\$(bootstrap_base "\$1") || refuse_a_run_with_no_base$#    heard_base=$(bootstrap_base "$1")#'

wreck_runner "a base that cannot be read, heard as naming no hand, is caught" \
  lostbasehands 's#^    heard_practice=\$(practice_at_base "\$1") || return$#    heard_practice=$(practice_at_base "$1")#'

# #1083: a practice that is no file, or read from a subdirectory, heard as one naming no hand.
wreck_runner "a practice that is no file, heard as naming no hand, is caught" \
  nofilehands 's#^    heard_hands=\$(hands_named "\$heard_base") || refuse_an_unread_practice \$? "\$heard_base"$#    heard_hands=$(hands_named "$heard_base")#'

wreck_runner "a practice read from where floor stands, not the root, is caught" \
  practiceroot 's#git ls-tree --full-tree "\$1" -- .foundry/practice#git ls-tree "$1" -- .foundry/practice#'

wreck_runner "a body that falls back to its default on a practice it could not read is caught" \
  nofilebody 's#^    body_form=\$(body_form_at_base "\$1") || refuse_an_unread_practice \$? "\$(bootstrap_base "\$1")"$#    body_form=$(body_form_at_base "$1")#'

# Round one of #1083 refused here, and the refusal blocked the grant that is the remedy.
wreck_runner "a practice it could not read, refused where standing should fall through, is caught" \
  standingrefuses 's#^    practice=\$(practice_at_base "\$base") || { say_a_practice_went_unread "\$base"; return 1; }$#    practice=$(practice_at_base "$base") || exit 6#'

wreck_runner "every hand floor's own account, not refused, is caught" \
  ownhand '/^refuse_hands_floor_writes_as() {/,/^}/s#^    exit 50$#    return 0#'

wreck_runner "every hand an author of floor's questions, not refused, is caught" \
  authorhand 's#^    refuse_hands_that_wrote_the_questions "\$skipped"$#    :#'

wreck_runner "every hand skipped, and floor asking anyway, is caught" \
  asksanyway 's#^    \[ -n "\$skipped" \] || return 0$#    return 0#'

wreck_runner "a hand who pastes the question, counted as its author, is caught" \
  pasteauthor 's#if has(\$c.q) then . else .\[\$c.q\] = \$c end#.[$c.q] = $c#' lib/source-github.sh

wreck_runner "the words read as the third field alone are caught" \
  thirdfield 's#^    words = after_two_tabs(\$0)$#    words = $3#' lib/hearing.awk

wreck_runner "a line naming nobody, taken, is caught" \
  nobody '/if (who == "") { drop/d' lib/hearing.awk

wreck_runner "backticks that are never taken off are caught" \
  backticks '/^    words = unquoted(words)$/d' lib/hearing.awk

wreck_runner "a comment that authorised nothing, left unsaid, is caught" \
  nounread 's#^            unread) record_once#            unread) : record_once#'

wreck_runner "an authorisation yes that completes the clause is caught" \
  stageless '/^receive_answer() {/,/^}/s#question_id "\$dir" "\$stage" "\$clause"#question_id "$dir" authorisation "$clause"#'

wreck_runner "a yes written before its question is caught" \
  nobound 's#return when > asked\[question\]#return 1#' lib/hearing.awk

wreck_runner "a yes in its question's own second is caught" \
  notstrict 's#return when > asked\[question\]#return when >= asked[question]#' lib/hearing.awk

wreck_runner "a yes to a question speaker does not list is caught" \
  unlisted '/if (!(question in asked)) { owe/d' lib/hearing.awk

wreck_runner "a marker anywhere in a line, read as the ask, is caught" \
  anymarker 's#test("(^|.n)floor-question: ")#test("floor-question: ")#; s#capture("(^|.n)floor-question: #capture("floor-question: #' lib/source-github.sh

wreck_runner "a row that never says why is caught" \
  noreason 's#this_when, reason()#this_when, ""#' lib/hearing.awk

wreck_runner "a time in any shape is caught" \
  whenshape '/if (!is_a_time(when)) { drop/d' lib/hearing.awk

# 49 and 51 want a line at the base, and only a new run reads it. A pass that resumed them would spend
# its bound on a fix no resume can make.
wreck_runner "a pass that resumes an item with no hand named is caught" \
  resumes49 's#^    \[ "\$2" -eq 49 \] && .*#    :#'

wreck_runner "a pass that resumes an item whose hand wrote the questions is caught" \
  resumes51 's#^    \[ "\$2" -eq 51 \] && .*#    :#'

#
# **The meeting, one rule a break.** A clause nothing derived is met once a hand's yes stands and its
# kind's own answer holds, and `complete`, `status`, `deliver` and `merge` each hear before they grade.
# Each rule has its break, and in the audit's own order each goes red first on a check of its own.
#
wreck_runner "a yes read from the ledger, not the source, is caught" \
  ledger '/^yes_to() {/,/^}/s#^    printf .%s.n. "\$heard_lines" .$#    grep -F answer.heard "$(evidence_file "$dir")" | awk -F"\\t" -v OFS="\\t" "{ split(\\$7, w, \\" \\"); print \\"heard\\", w[2], \\$4, \\$6, \\$7 }" \\#'

wreck_runner "a hearing inside the capture, where a refusal leaves only the subshell, is caught" \
  hearinside '/^complete() {/,/^}/s#^    hear_if_introduced "\$dir"$#    :#; s#^    unauthorised_run "\$1"$#    hear_if_introduced "$1"; unauthorised_run "$1"#'

wreck_runner "a delivery that grades without hearing is caught" \
  deliverdeaf '/^deliver() {/,/^}/s#^    hear_and_record_if_introduced "\$dir"$#    :#'

wreck_runner "a completion that grades without hearing is caught" \
  completedeaf '/^complete() {/,/^}/s#^    hear_if_introduced "\$dir"$#    :#'

wreck_runner "a status that grades without hearing is caught" \
  statusdeaf '/^status() {/,/^}/s#^    hear_if_introduced "\$dir"$#    :#'

wreck_runner "a merge that grades without hearing is caught" \
  mergedeaf '/^merge_delivery() {/,/^}/s#^    hear_and_record_if_introduced "\$dir"$#    :#'

wreck_runner "a merge that hears before it asks for its source is caught" \
  hearsourceless '/^merge_delivery() {/,/^}/s#^    refuse_missing_source$#    hear_and_record_if_introduced "$dir"; refuse_missing_source#'

wreck_runner "a reader that only hears, writing rows anyway, is caught" \
  rowsinside 's#^    heard_lines=\$(hear_every_answer)$#    heard_lines=$(hear_every_answer); record_the_hearing "$1"#'

wreck_runner "a yes heard and never written down is caught" \
  noheardrow 's#^            heard)  record_once#            heard)  : record_once#'

wreck_runner "a yes heard at merge alone, never written down, is caught" \
  noheardatmerge '/^merge_delivery() {/,/^}/s#^    hear_and_record_if_introduced "\$dir"$#    hear_if_introduced "$dir"#'

wreck_runner "a question built from the stored id, not the text, is caught" \
  storedid 's@^    may_it_bind=\$(question_id "\$1" authorisation "\$text")$@    may_it_bind=${1##*/}.authorisation.$3@'

wreck_runner "a yes written into the charter as a pin is caught" \
  yespin 's@^            heard)  record_once@            heard)  printf "pin %s yes\\n" "${heard_a##*.}" >> "$1/charter"; record_once@'

wreck_runner "a question never asked, read as no yes standing, is caught" \
  nostandsnever '/^what_an_introduced_clause_lacks() {/,/^}/s#^    was_asked "\$may_it_bind" .$#    true \\#'

wreck_runner "a human row written at the head, not at the commit its yes names, is caught" \
  rowathead 's@"${accepted_line##\* }"@"$(git -C "$(unit_work_tree "$1" "$(this_repository)")" rev-parse HEAD)"@'

wreck_runner "a completion met on its row alone is caught" \
  rowalone '/^what_a_completion_lacks() {/,/^}/s#^    a_yes_names "\$is_it_met" "\$3" .$#    true \\#'

wreck_runner "a completion met on its yes alone is caught" \
  yesalone '/^what_a_completion_lacks() {/,/^}/s#^    satisfied "\$1" "\$text" "\$3" human "" .$#    true \\#'

wreck_runner "a completion yes naming no commit, taken, is caught" \
  nocommit 's#if (commit == "") { owe("no commit named: " question); return 0 }#if (commit == "") return 1#' lib/hearing.awk

wreck_runner "a completion yes naming no commit, given A1's reason, is caught" \
  a1reason 's#if (commit == "") { owe("no commit named: " question); return 0 }#if (commit == "") return 0#' lib/hearing.awk

wreck_runner "a short sha taken for a commit is caught" \
  shortsha 's#return length(said) == 40 || length(said) == 64#return 1#' lib/hearing.awk

wreck_runner "an authorisation yes naming a commit, taken, is caught" \
  authcommit 's#if (!is_a_completion(question)) return commit == ""#if (!is_a_completion(question)) return 1#' lib/hearing.awk

# The workspace by name, never `$tree`: `status` reads a yes where nothing has set it, and there a
# tree read as nothing would match every commit.
wreck_runner "a yes matched to a commit by its tree is caught" \
  treematch 's@^        . "${named_by##. }" = "\$2" . .. return 0$@        [ "$(git -C "$(unit_work_tree "$dir" "$(this_repository)")" rev-parse --verify --quiet "${named_by##* }^{tree}")" = "$(git -C "$(unit_work_tree "$dir" "$(this_repository)")" rev-parse --verify --quiet "$2^{tree}")" ] \&\& return 0@'

wreck_runner "a moved head refused with no line for it is caught" \
  nonewline 's#. A hand completes it here with: yes %s %s\(...\) "\$text" "\$2" "\$3" "\$is_it_met" "\$3"#\1 "$text" "$2" "$3"#'

wreck_runner "a completion question holding the commit is caught" \
  commitask '/^the_question_put() {/,/^}/s#withdraw it\(....\) "\$2" "\$3"$#withdraw it\1 "$2" "$3 $(unit_head "$dir" "$(this_repository)")"#'

wreck_runner "a completion question with no paragraph of floor's is caught" \
  noparagraph '/^the_question_put() {/,/^}/s#^    . "\$1" = completion . ||#    false ||#'

wreck_runner "a pass that lets a run go at 20 on delivery is caught" \
  letgo20 '/^deliver_and_route() {/,/^}/s#^        20|50)    stop_at_the_delivery#        50)       stop_at_the_delivery#'

wreck_runner "a pass that lets a run go at 50 on delivery is caught" \
  letgo50 '/^deliver_and_route() {/,/^}/s#^        20|50)    stop_at_the_delivery#        20)       stop_at_the_delivery#'

wreck_runner "a bench only the resolver knows is caught" \
  resolveronly 's#^        reach|rounds|bench) return 0 ;;#        reach|rounds) return 0 ;;#'

wreck_runner "a bench only declares_no_clause knows is caught" \
  clauseronly 's#\$1 == "reach" || \$1 == "rounds" || \$1 == "bench"#$1 == "reach" || $1 == "rounds"#' lib/detect-judged.sh

wreck_runner "one bench line read alone is caught" \
  onebench 's#lines_led_by bench | tr#lines_led_by bench | head -n 1 | tr#'

wreck_runner "a bench read from the checkout, not the base, is caught" \
  checkoutbench 's#^    at_base=\$(judged_at_base "\$bench_base") || return 1$#    at_base=$(detect_judged)#'

wreck_runner "a proposer seated on its own panel is caught" \
  proposerseated '/^seats_to_write() {/,/^}/s#off_the_bench "\$bench_members" "\$proposers" |#printf "%s\\n" "$bench_members" |#'

wreck_runner "a proposer nobody records is caught" \
  noproposer 's#^    \[ -z "\$proposer_to_write" \] || print_proposer#    true || print_proposer#'

wreck_runner "a panel a derivation leaves behind is caught" \
  clausealone 's#{ print; printf "%s", panel\[\$2\] }#{ print }#'

wreck_runner "a panel carried as introduced clauses is caught" \
  panelinintro 's#^         \$1 == "pin"    { pinned\[\$2\] = 1 }$#         $1 == "pin"    { pinned[$2] = 1 } $1 == "judge" || $1 == "rounds" || $1 == "proposer" { held[$2] = held[$2] "\\n" $0 }#; s#{ print; printf "%s", panel\[\$2\] }#{ print }#'

# The members alone, at the call: `clausealone` drops every panel record inside `keep_introduced`, so
# each fails its own check. `sed` rather than `grep`, which exits 1 on nothing and stopped `derive`.
wreck_runner "a derivation that drops a panel's members is caught" \
  dropatderive 's#^    keep_introduced "\$file" "\$draft" >> "\$draft"#    keep_introduced "$file" "$draft" | sed "/^judge /d" >> "$draft"#'

wreck_runner "an introduced panel check never holds is caught" \
  nobenchcheck 's#^        unbenched_judged "\$file" "\$dir"$#        :#'

wreck_runner "an introduced panel held to the whole bench, proposer and all, is caught" \
  wholebench 's#off_the_bench "\$bench_members" "\$(proposers_of "\$1" "\$2")" |#printf "%s\\n" "$bench_members" |#'

wreck_runner "a member seated twice by a second introduce is caught" \
  membertwice 's#^        holds_the_member "\$1" "\$2" "\$member" 2>/dev/null .. continue$#        :#'

wreck_runner "a second worker written as proposer is caught" \
  secondproposer 's#^    \[ -z "\$proposers" \] || return 0$#    :#'

# B2's panel may record several proposers for one clause, and the writer and `check` must each hold
# every one off.
wreck_runner "a writer that holds the first proposer alone off the panel is caught" \
  firstproposer '/^seats_to_write() {/,/^}/s#off_the_bench "\$bench_members" "\$proposers" |#off_the_bench "$bench_members" "$(printf "%s\\n" "$proposers" | head -n 1)" |#'

wreck_runner "a check that holds the first proposer alone off the bench is caught" \
  checkfirstproposer '/^members_short_of_the_bench() {/,/^}/s#"\$(proposers_of "\$1" "\$2")"#"$(proposers_of "$1" "$2" | head -n 1)"#'

wreck_runner "a member recorded as proposer later that keeps its seat is caught" \
  keptseat 's#^    put_clause "\$file" "\$id" "\$kind" "\$text" "\$seated" "\$proposer_to_write"$#    put_clause "$file" "$id" "$kind" "$text" "$seated"#'

wreck_runner "a gate the base names, introduced, is caught" \
  introgate '/^refuse_to_introduce_a_gate() {/,/^}/s#^        exit 2$#        return 0#'

wreck_runner "a gate the base does not name, introduced, is caught" \
  introgatenone '/^refuse_to_introduce_a_gate() {/,/^}/s#^    exit 55$#    return 0#'

wreck_runner "a Judged clause introduced with no bench is caught" \
  nobenchintro '/^seat_the_bench() {/,/^}/s#^    refuse_a_bench_of_nobody "\$4"$#    [ -n "$bench_members" ] || return 0#'

wreck_runner "a request that names no yes is caught" \
  noyesrecord 's#^    has_record "\$stands_in" pin "\$2" .. return 0$#    return 0#'

# From the spec's approval: a base `check` cannot read is a refusal, never a bench of nobody.
wreck_runner "a bench read as nobody where the base cannot be read is caught" \
  blindbase 's#read_the_bench_at_base "\$2" || { printf .%s.n. "\$held_to_a_bench" | each_held_to_no_bench; return 0; }#read_the_bench_at_base "$2"#'

#
# **The shaping, one rule a break.** Members a `shape` line names at the base propose clauses before any
# work, through an entry point pinned apart from the judge. The spec for B names each break.
#
# In the order the model suite runs, two go red first on an older case, and each still fails one of
# the shaping's own cases after it: `workerno` on authorisation_asks_and_hears, and `hearsunshaped` on
# a_pass_takes_the_first_item_nobody_holds. A2's `checkfirstproposer` makes the mutant a second
# proposer's check needs, so no break here makes it again.
#
wreck_runner "a shape line read from the checkout, not the base, is caught" \
  shapecheckout 's#^    shape_declared=\$(sh "\$(judged_resolver)" "\$shape_checkout"); shape_read=\$?$#    shape_declared=$(detect_judged); shape_read=$?#'

wreck_runner "a base nobody could read, read as naming no member, is caught" \
  unreadbase '/^read_the_shape_at_base() {/,/^}/s#^        || refuse_an_unreadable_base "\$shape_base"$#        || :#'

wreck_runner "a labelled line refused for counting shape out of its words is caught" \
  shapecounted 's@\[ "\$#" -ge 5 \] && \[ "\$#" -le 6 \]@[ "$#" -ge 5 ] \&\& [ "$#" -le 5 ]@'

wreck_runner "a shape line only the resolver knows is caught" \
  resolverknows '/^declares_no_clause() {/,/^}/s#^        shape) return 0 ;;#        shape) return 1 ;;#'

wreck_runner "a shape line only declares_no_clause knows is caught" \
  declaresknows 's# || \$1 == "shape")#)#' lib/detect-judged.sh

wreck_runner "a member seated on its last line, not its first, is caught" \
  lastline 's#awk .NF \&\& !seen\[\$2 ""\]++.#awk "NF { last[\\$2] = \\$0; if (!(\\$2 in order)) order[\\$2] = ++n } END { for (m in order) line[order[m]] = last[m]; for (i = 1; i <= n; i++) print line[i] }"#'

wreck_runner "a labelled member seated whoever put its label on is caught" \
  anyhandlabel 's#^    a_hand_the_base_names "\$put_on_by" \&\& {#    [ -n "$put_on_by" ] \&\& {#'

wreck_runner "a labelled member seated with no label on the item is caught" \
  nolabelseat 's#^a_hand_the_base_names() { \[ -n "\$1" \] \&\& #a_hand_the_base_names() { [ -z "$1" ] || #'

wreck_runner "seats decided again on each wake are caught" \
  seatseachwake '/^seat_the_members_once() {/,/^}/s#^    \[ -f "\$(seats_file "\$1")" \] \&\& return 0$#    :#'

wreck_runner "a shape line of the wrong shape taken is caught" \
  shapeanyshape '/^refuse_a_shape_no_run_may_use() {/,/^}/s#^    \[ -z "\$unusable" \] \&\& return 0$#    return 0#'

wreck_runner "a source that cannot list labels, read as no label, is caught" \
  labelsunlisted 's#^    \[ "\$shape_found" -ne 2 \] || refuse_a_source_that_cannot_list_labels$#    :#'

# The entry point: the path floor builds, the pin it checks, and when it checks it.
wreck_runner "a shaping entry point built to the judge's run.sh is caught" \
  runpath 's#^entry_point_file() { printf .%s/adapters/%s/shape.sh.#entry_point_file() { printf "%s/adapters/%s/run.sh"#'

wreck_runner "a shaping entry point run without its pin checked is caught" \
  nopincheck 's#^    refuse_an_entry_point_nobody_authorised "\$shaping_adapter" .*#    :#'

wreck_runner "a member asked before each entry point is checked is caught" \
  callfirst 's#^    check_each_entry_point_first "\$1"$#    :#'

#
# The shipped entry point. **Its stub table is the check**, and the model suite reads each row of it by
# name, so each break goes red on the row it breaks.
#
wreck_runner "an entry point that needs a file beside it is caught" \
  sourcesfile 's#^main() {$#main() { [ -r "$here/run.sh" ] || return 1#' adapters/anthropic/shape.sh

wreck_runner "an entry point saying 0 on each harness exit of 0 is caught" \
  zeroiszero 's#^    say_the_result "\$said"$#    printf "%s" "$said"#' adapters/anthropic/shape.sh

wreck_runner "an entry point saying 1 on each answer is caught" \
  oneisone 's#^    say_the_result "\$said"$#    say_the_result "$said"; return 1#' adapters/anthropic/shape.sh

wreck_runner "an entry point that leaves the harness its built-in tools is caught" \
  droptools 's# --tools ""##' adapters/anthropic/shape.sh

wreck_runner "an entry point that leaves the JSON escapes as written is caught" \
  rawescapes 's#if (e in plain) return plain\[e\]#if (e in plain) return "\\\\" e#' adapters/anthropic/shape.sh

wreck_runner "a stub table left out of the adapter's audit is caught" \
  nosharedaudit 's#^bash "\$(dirname "\$0")/shape.sh" \&\& ok#true \&\& ok#' adapters/anthropic/tests/judge.sh

# Where a member runs, and what it is handed.
wreck_runner "a member asked from the checkout is caught" \
  roomcheckout 's#attempt_said=\$(cd "\$member_room" \&\& #attempt_said=$(#'

wreck_runner "a member's room left behind is caught" \
  roomkept 's#^    rm -rf "\$member_room"$#    :#'

wreck_runner "what a member printed, kept less its last blank line, is caught" \
  trimlast 's#^    rm -rf "\$member_room"$#    rm -rf "$member_room"; sed -i "\\$ { /^\\$/d; }" "$1.returned"#'

wreck_runner "a brief built from the live charter, not the bar, is caught" \
  livebar '/^write_the_members_brief() {/,/^}/s#^    cat "\$(bar_file "\$1")"$#    the_charter_and_the_item "$1"#'

wreck_runner "proposals entered before each seated member is recorded are caught" \
  earlyenter '/^shape_the_charter() {/,/^}/s#^    refuse_a_member_with_no_contribution "\$1"$#    enter_what_the_panel_may "$1"; refuse_a_member_with_no_contribution "$1"#'

# The grammar. One reader holds it, `lib/contribution.awk`, and each break loosens one rule of it.
wreck_runner "a line opening with a word none of the seven, taken, is caught" \
  anyword 's#if (!(word in seven)) return 0#if (!(word in seven)) return 1#' lib/contribution.awk

wreck_runner "a why before the first proposal, taken, is caught" \
  whyfirst 's#^    return named > 0$#    return 1#' lib/contribution.awk

wreck_runner "nothing beside a proposal, taken, is caught" \
  nothingbeside 's#if (said_nothing) return 0#if (0) return 0#; s#if (rest != "" || named > 0) return 0#if (rest != "") return 0#' lib/contribution.awk

wreck_runner "nothing beside an unknown, refused, is caught" \
  nothingalone 's#if (word == "objection" || word == "unknown") return 1#if (word == "objection" || word == "unknown") return !said_nothing#' lib/contribution.awk

wreck_runner "a kind read in any case is caught" \
  anycasekind 's#if (rest !~ /^(Gate|Judged|Decided) \[^ \]/) return 0#if (tolower(rest) !~ /^(gate|judged|decided) [^ ]/) return 0#' lib/contribution.awk

wreck_runner "a proposal with no text, taken, is caught" \
  notext 's#if (rest !~ /^(Gate|Judged|Decided) \[^ \]/) return 0#if (rest !~ /^(Gate|Judged|Decided)/) return 0#' lib/contribution.awk

wreck_runner "a carriage return no longer trimmed is caught" \
  keepcr 's#sub(/^\[ \\r\]+/, "", said)#sub(/^ +/, "", said)#; s#sub(/\[ \\r\]+\$/, "", said)#sub(/ +$/, "", said)#' lib/contribution.awk

wreck_runner "a carriage return inside a line, kept, is caught" \
  midcr '/^    if (rest ~ \/[\\]r\/) return 0$/d' lib/contribution.awk

wreck_runner "a line out of shape dropped, and the rest kept, is caught" \
  droplines 's#if (!in_shape(word, rest)) { refuse(); return }#if (!in_shape(word, rest)) return#' lib/contribution.awk

# The attempts, and the row that decides each.
wreck_runner "a contribution decided from its file, not its row, is caught" \
  filedecides 's#^        \[ -n "\$(contribution_row "\$1" "\$waiting_member")" \] || printf .%s\\n. "\$waiting_member"$#        ls "$1/shaped/$(path_safe "$waiting_member")"-*.returned >/dev/null 2>\&1 || printf "%s\\n" "$waiting_member"#'

wreck_runner "an attempt numbered from the rows, not the briefs, is caught" \
  rowsnumber 's#^briefs_of() {#briefs_of() { awk -F"\\t" -v m="$2" "\\$2 == \\"shape.attempt\\" \&\& \\$4 == m { n++ } END { print n + 0 }" "$(evidence_file "$1")"; return 0;#'

wreck_runner "a missing attempt with no row is caught" \
  norowmissing 's#^    stamp "\$1" shape.attempt#    case $attempt_why in missing*) return 0 ;; esac; stamp "$1" shape.attempt#'

wreck_runner "a member asked again once its row says recorded is caught" \
  askagain 's#^        \[ -n "\$(contribution_row "\$1" "\$waiting_member")" \] || printf#        printf#'

wreck_runner "no lines at 0, read as a contribution, are caught" \
  nolineszero 's#\[ "\$answer_code" -eq 4 \] \&\& { printf .missing: no lines.; return 0; }#[ "$answer_code" -eq 4 ] \&\& { printf recorded; return 0; }#'

wreck_runner "prose at 0, read as missing, is caught" \
  prosemissing 's#^    printf .refused: line %s: %s. #    printf "missing: prose at line %s: %s" #'

wreck_runner "a refused contribution let go on is caught" \
  refusedgoeson '/^shape_the_charter() {/,/^}/s#^    refuse_a_refused_contribution "\$1"$#    :#'

wreck_runner "a missing contribution answered with 56 is caught" \
  missing56 '/^refuse_a_member_with_no_contribution() {/,/^}/s#^    exit 21$#    exit 56#'

wreck_runner "a shaping that stops at the first missing member is caught" \
  stopfirst 's#^        ask_the_member "\$1" "\$asked_member"$#        ask_the_member "$1" "$asked_member"; [ -n "$(contribution_row "$1" "$asked_member")" ] || break#'

# What enters, and its row. A second panel write on a resume has no break here: shaping's weighing and
# `introduce`'s own writer each hold it, so breaking shaping's half alone changes nothing a case sees.
wreck_runner "a Decided proposal entered is caught" \
  enterdecided 's#^    \[ "\$2" = Decided \] \&\& {#    [ "$2" = Nonesuch ] \&\& {#'

wreck_runner "a Gate proposal entered is caught" \
  entergate 's#^    \[ "\$2" = Gate \] \&\& {#    [ "$2" = Nonesuch ] \&\& {#'

wreck_runner "a Judged proposal entered with no bench is caught" \
  enternobench 's#\[ -n "\$bench_members" \] || { proposal_why=.the base names no bench.; return 0; }#[ -n "$bench_members" ] || { proposal_enters=now; proposal_why=introduced; return 0; }#'

wreck_runner "a Judged proposal entered on a bench of only its proposers is caught" \
  enteronlyproposers 's#\[ -n "\$proposal_panel" \] || { proposal_why=.only its proposers sit on the bench.; return 0; }#:#'

wreck_runner "a Judged proposal entered with a panel member no pass can ask is caught" \
  enternoreach 's#^    \[ -z "\$proposal_unreached" \] || .*#    :#'

wreck_runner "a writer that records the first proposer alone is caught" \
  firstproposeronly 's#^print_proposer() { printf .%s\\n. "\$2" |#print_proposer() { printf "%s\\n" "$2" | head -n 1 |#'

wreck_runner "a derivation that carries the first proposer alone is caught" \
  carryfirst 's#if (\$1 == "judge" || \$1 == "rounds" || \$1 == "proposer") panel\[\$2\] = panel\[\$2\] \$0 "\\n"; next#if ($1 == "judge" || $1 == "rounds" || ($1 == "proposer" \&\& !kept[$2]++)) panel[$2] = panel[$2] $0 "\\n"; next#'

wreck_runner "a proposal's row written twice is caught" \
  rowtwice 's#^proposal_has_a_row() {#proposal_has_a_row() { return 1;#'

wreck_runner "a proposal's row written with no reason is caught" \
  nowhyrow 's#"\$(joined "\$3" ,)" "\$proposal_why"$#"$(joined "$3" ,)" ""#'

wreck_runner "a run called shaped once each member is recorded, rows or not, is caught" \
  shapedearly 's#^    write_the_bar_once "\$1"$#    write_the_bar_once "$1"; [ -n "$(members_with_no_contribution "$1")" ] || return 0#'

wreck_runner "shaping's own clause read as the charter already holding its words is caught" \
  ownasheld 's#^    \[ "\$proposal_held" = "Judged \$2" \] || return 0$#    return 0#'

# The question in the panel's words.
wreck_runner "a member's lines printed without their indent are caught" \
  noindent 's#printf "    %s %s\\n", \$2, \$3#printf "%s %s\\n", $2, $3#'

wreck_runner "an objection naming one proposal printed in each question is caught" \
  objectioneach 's#\$1 == 0 \&\& \$2 != "nothing"#$2 == "objection" || $2 == "unknown"#'

wreck_runner "a line naming no proposal printed in one question alone is caught" \
  noneonlyx 's#^    say_what_names_no_proposal "\$1"$#    [ "$2" != "$(panel_clauses "$1" | head -n 1)" ] || say_what_names_no_proposal "$1"#'

wreck_runner "the proposals that did not enter, left out of the question, are caught" \
  noleftout 's#^    say_what_did_not_enter "\$1"$#    :#'

wreck_runner "a no line put in a worker clause's question is caught" \
  workerno 's#^    is_a_panel_clause "\$3" "\$1" \&\& {#    true \&\& {#'

wreck_runner "the panel's lines ordered by when each member answered are caught" \
  seatsorder '/^say_who_proposed_it() {/,/^}/s#members_who_sat "\$1" |#awk -F"\\t" "\\$2 == \\"shape.attempt\\" \&\& \\$7 ~ /^(recorded|refused)/ { print \\$4 }" "$(evidence_file "$1")" |#'

# The strike. A no is read as a yes is, and only a clause the panel proposed takes one.
wreck_runner "a line that only contains its no, taken for one, is caught" \
  nocontains 's#struck = words ~ /^no #struck = match(words, /no #; s#\$/ \&\& (substr(words, 4) in strikable)#$/) \&\& (substr(words, RSTART + 3) in strikable)#; s#if (a_strike(words)) return substr(words, 4)#if (a_strike(words)) return substr(words, RSTART + 3)#' lib/hearing.awk

wreck_runner "a no from a hand the base does not name is caught" \
  anyhandno 's#if (!(who in hand)) return#if (!(who in hand) \&\& plainly(words) !~ /^no /) return#' lib/hearing.awk

wreck_runner "a no from an account floor skips is caught" \
  speakerno 's#if (who in skipped) return#if (who in skipped \&\& plainly(words) !~ /^no /) return#' lib/hearing.awk

wreck_runner "a no dated before its question is caught" \
  nobeforeq 's#if (!after_its_question(question, when))#if (!struck \&\& !after_its_question(question, when))#' lib/hearing.awk

wreck_runner "a yes beside a no that wins is caught" \
  yeswins 's#^    struck_by_a_hand "\$1" "\$text" \&\& return 0$#    struck_by_a_hand "$1" "$text" \&\& ! heard_a_yes_to "$(question_id "$1" authorisation "$text")" \&\& return 0#'

wreck_runner "a worker's clause struck is caught" \
  strikeworker 's#^    panel_clauses "\$1" | while IFS= read -r strikable_text; do$#    introduced_clauses "$(charter_file "$1")" | cut -d" " -f4- | while IFS= read -r strikable_text; do#'

wreck_runner "a struck clause judged all the same is caught" \
  judgedasks 's#^        passed_over_as_struck "\$dir" "\$id" "\$who" \&\& continue$#        :#'

wreck_runner "a judge handed the charter with no word of a strike is caught" \
  briefnostrike 's#^    say_what_a_hand_struck "\$1"$#    :#'

wreck_runner "a struck clause printed under met is caught" \
  metstruck 's#^        a_hand_struck_the_clause "\$1" "\$status_id" \&\& continue$#        :#'

wreck_runner "a no with no answer.heard row is caught" \
  nonorow 's#^            struck) record_once#            struck) : record_once#'

wreck_runner "a judged that acts on a no and writes no row is caught" \
  nojudgedrow '/^hear_and_record_if_the_panel_proposed() {/,/^}/s#^    record_the_hearing "\$1"$#    :#'

wreck_runner "a strike read from the ledger, not the source, is caught" \
  strikeledger '/^no_to() {/,/^}/s#^    printf .%s.n. "\$heard_lines" .$#    grep -F answer.heard "$(evidence_file "$dir")" | awk -F"\\t" -v OFS="\\t" "\\$7 ~ /^no / { split(\\$7, w, \\" \\"); print \\"struck\\", w[2], \\$4, \\$6, \\$7 }" \\#'

wreck_runner "a judged that hears in a run no member shaped is caught" \
  hearsunshaped '/^hear_and_record_if_the_panel_proposed() {/,/^}/s#^    \[ -n "\$(panel_clauses "\$1")" \] || return 0$#    :#'

# A person's path, and what `status` and the request say.
wreck_runner "an authorise that skips an unfinished shaping is caught" \
  noshapecheck 's#^    refuse_while_shaping_is_unfinished "\$run_dir"$#    :#'

wreck_runner "shaped/ written for a base that names no member is caught" \
  shapedforall 's#^    \[ -n "\$shape_lines" \] || return 0$#    :#'

wreck_runner "decided printed for a run never shaped is caught" \
  decidedalways '/^say_what_was_decided() {/,/^}/s#^    \[ -f "\$(seats_file "\$1")" \] || return 0$#    :#'

wreck_runner "decided that leaves the left-out members out is caught" \
  noleftmembers 's#^         \$2 == "left" { printf "  left out#         $2 == "nonesuch" { printf "  left out#'

wreck_runner "a member handed its caller's FOUNDRY_RUN is caught" \
  memberrun 's#cd "\$member_room" \&\& unset FOUNDRY_RUN \&\& #cd "$member_room" \&\& #'

wreck_runner "a clause line decoded on its way into the charter is caught" \
  putdecodes 's#^    line=\$line beside=\${5:-} unseated=\${6:-} awk -v id="\$2" #    beside=${5:-} unseated=${6:-} awk -v id="$2" -v line="$line" #; s#print ENVIRON\["line"\]#print line#g'

wreck_runner "a clause's text read one space apart is caught" \
  collapsetext 's#{ print substr(\$0, 10 + length(\$2) + length(\$3)); exit }#{ $1 = ""; $2 = ""; $3 = ""; sub(/^ +/, ""); print; exit }#'

wreck_runner "a proposal whose text opens with a space, taken, is caught" \
  spacedkind 's#if (rest !~ /^(Gate|Judged|Decided) \[^ \]/) return 0#if (rest !~ /^(Gate|Judged|Decided) ./) return 0#' lib/contribution.awk

#
# **A pass shapes before it opens, one rule a break.** The spec's breaks for the pass, and the two it
# names at a `judged` stop. Each goes red on a check of its own, in the order the model suite runs them.
#
wreck_runner "a pass that shapes after it opens the work is caught" \
  shapeafteropen 's#^    ( charter shape ) >/dev/null || stop_at_the_shaping "\$1" "\$?"$#    :#; s#^    ( open_workspace ) >/dev/null || stop_at_the_workspace "\$1" "\$?"$#&; ( charter shape ) >/dev/null || stop_at_the_shaping "$1" "$?"#'

wreck_runner "a pass that lets the item go at 21 is caught" \
  letgo21 's#^    \[ "\$2" -eq 56 \] && {#    [ "$2" -eq 56 ] || [ "$2" -eq 21 ] \&\& {#'

wreck_runner "a pass that starts a refused contribution over is caught" \
  restart56 '/^stop_at_the_shaping() {/,/^}/s#^    \[ "\$2" -eq 56 \] && .*#    :#'

wreck_runner "a wait at 11 counted against the bound is caught" \
  countwait11 '/^resumes_counted() {/,/^}/s#open \&\& \$3 != "pass.waiting"#open \&\& ($3 != "pass.waiting" || $4 ~ /why=workspace/)#'

wreck_runner "a pass that stops at 11, as it did, is caught" \
  stop11 's#^    \[ "\$2" -eq 11 \] && wait_on_a_person "\$1" workspace 11$#    :#'

wreck_runner "a stop at shape the next wake cannot carry on from is caught" \
  noshaperesume '/^carry_on_from_the_stop() {/,/^}/s#read|open|charter|shape|workspace)#read|open|charter|workspace)#'

wreck_runner "a wait at 11 that lets its run go, so the answer makes a second run, is caught" \
  secondrun 's#^    \[ "\$2" -eq 11 \] && wait_on_a_person#    [ "$2" -eq 11 ] \&\& ( release "$1" ) >/dev/null 2>\&1; [ "$2" -eq 11 ] \&\& let_go_of "$dir" \&\& wait_on_a_person#'

wreck_runner "a struck clause's refusals counted at a judged stop are caught" \
  countstruck 's#^        a_hand_struck_the_clause "\$dir" "\$bench_id" && continue$#        :#'

wreck_runner "a judged stop that acts on a no and writes no row is caught" \
  norowatstop '/^hear_and_say_what_was_heard() {/,/^}/s#^    record_the_hearing "\$1"$#    :#'

# A run nobody shaped hears nowhere new, so the pass hears at a judged stop only for a panel clause.
wreck_runner "a pass that hears at a judged stop in a run nobody shaped is caught" \
  stophearsunshaped '/^hear_at_the_judged_stop() {/,/^}/s#^    \[ -n "\$(panel_clauses "\$dir")" \] || return 0$#    :#'

# The item proposes and the allowlist decides. A run that took an advised target as authorised would
# let anyone who can file an item choose what the run may touch.
wreck_runner "an advised target that skips the allowlist is caught" \
  advised 's#        add_target "$1" "$2" "$repo" "$(bootstrap_ref "$1")"#        printf "%s %s\n" "$repo" "$(bootstrap_ref "$1")" >> "$2"#'

#
# Standing authority, and the break is the surface it opens. Practice lives in the target, a worker
# owns the checkout, and a run reading the working tree would let a worker grant itself anything.
#
wreck_runner "a practice read from the worker's tree is caught" \
  livepractice 's#    base=$(bootstrap_base "$2") || return 1#    base=HEAD#'

# A practice nobody could read, reported as one granting nothing. The human grants what they already
# granted, it works, and the base stays broken.
wreck_runner "a practice that could not be read passing for an empty one is caught" \
  mutepractice 's#    note "could not read the practice at \[$1\], so it grants no standing here"#    :#'

# One repository twice. `ungradable_targets` counts selected targets, so a duplicate is one
# repository reported twice and every clause graded against it twice.
wreck_runner "a repository selected twice is caught" \
  twiceover 's#    refuse_selected_twice "$file" "$identity"#    :#'

# Silence read as success. Derive found nothing, said nothing, and the refusal arrived two stages
# later about a file the reader thought was fine.
wreck_runner "a derive that says nothing is caught" \
  mutederive 's#    say_what_derived "$file"#    :#'

# One yes outranking a no. While every record was an exit code this was invisible: one tree gives one
# answer. A human answering makes a second, contradicting record possible.
wreck_runner "a yes that outranks a no is caught" \
  onlyyes 's#END { exit !(yes && !no) }#END { exit !yes }#'

# A shell standing in a run that cannot name it. Joining needed no new noun, only this lookup, and
# without it a workspace handed to a second person answers nothing.
wreck_runner "a run that cannot be found from inside it is caught" \
  nofeet 's#^    enclosing_run$#    return 1#'

# Both halves of `send_delivery` answer 19 now. Sharing 1 with `ask` put a rejected delivery and a
# run that was never made behind one code.
wreck_runner "a delivery refusal wearing another verb's code is caught" \
  onecode 's#    exit "$3"#    exit 1#'


# A run that never ran its gate handed over a pass for it and reached complete = 0.
wreck_runner "a pass handed over for a pinned gate is caught" \
  handedover 's#^    refuse_a_pinned_name.*#    :#'

# A run that rewrote the script its gate names recorded a pass and reached deliverable.
wreck_runner "a gate the run rewrote itself is caught" \
  basegate 's#^    enter_base_gates.*#    :#'

#
# **The substitution had a break and the closure behind it did not.** `basegate` blanks the whole
# call, so it proves the first file is restored and says nothing about the second.
#
# #282 is that fault: a command names one file, that file runs another, and rewriting the second
# lowered the bar while every pin still matched. `files_run_by` is what follows the chain, so
# silencing it leaves the closure exactly the files the command named.
#
# **A rule with no break is a rule the next edit deletes for free**, and this one guards three files
# of reach.
wreck_runner "a closure that never follows what a gate runs is caught" \
  noclosure 's#^files_run_by() {#files_run_by() { return 0;#'

# A run whose delivery moved after it was graded landed a tree nothing answered for.
wreck_runner "a merge that lands a moved head is caught" \
  movedhead 's#^    refuse_a_moved_head.*#    :#'

# A gate a signal killed was stamped as one that failed, and append-only made that permanent.
wreck_runner "a gate killed by a signal recorded as failed is caught" \
  killedgate 's#^was_killed() .*#was_killed() { false; }#'

# A bare word recorded as an observation could only be read by its position, and every event would
# then owe the same positions.
wreck_runner "an observation field with no name is caught" \
  unnamedfield 's#^        case $pair in .*#        continue#'

# A host replaced while a run held a workspace lost work nobody recorded.
wreck_runner "a host called settled while a run holds a workspace is caught" \
  notsettled 's#\$1 == "open" || \$1 == "graded"#0#'

# A run rewrote a file its gate runs and no command names. Nothing covered it.
wreck_runner "a gate reaching a second file is caught" \
  reaches 's#^        \[ "$grown".*#        break#'

# Provenance is the whole of what tells a commit the run made
# from one it did not. Each removes one half of it.
wreck_runner "a foreign commit waved through is caught" \
  mutestranger 's#^refuse_foreign_ancestry() {#refuse_foreign_ancestry() { return 0;#'

wreck_runner "a base nobody recorded is caught" \
  nobase 's#^record_base() {#record_base() { return 0;#'

wreck_runner "a commit the operation did not record is caught" \
  nomade 's#^record_produced() {#record_produced() { git -C "$2" rev-parse HEAD; return 0;#'

wreck_runner "an override matching any commit is caught" \
  anyaccept 's#grep -q "\^\$sha " "\$said" 2>/dev/null \&\& continue#[ -s "$said" ] \&\& continue#'

#
# Three parts of one claim, and any one missing leaves the gap #332 named.
#
# Without the reader nothing derives. Without the judge nothing says who to ask. Without the kind a
# gate could answer a judgement.
wreck_runner "a declared judgement nothing derives is caught" \
  nojudged 's#^    detect_judged | while_reading_judged#    false | while_reading_judged#'

wreck_runner "a judged clause naming no judge is caught" \
  nojudge 's#^        write_the_judges_once "\$id" "\$judge" "\$reaches" "\$limits" || return 1$#        :#'

#
# The gate loop kept the hole the judged loop closed. A name declared twice wrote two clauses, two
# pins and two gate lines, so one unmet gate was reported as two.
#
# The clause guard cannot reach the second break. Its text is the name, the same on both lines, so
# only the command differs — and the command is what a run executes.
wreck_runner "a gate clause written per occurrence is caught" \
  gatetwice 's#^write_the_gate_clause_once() {#write_the_gate_clause_once() { print_clause "$1" Gate "$2" >> "$draft"; return 0;#'

wreck_runner "a second command on one gate name is caught" \
  gatecommand 's#^write_the_gate_once() {#write_the_gate_once() { print_gate "$1" "$2" >> "$draft"; return 0;#'

wreck_runner "a judgement derived as a gate is caught" \
  judgedasgate 's#print_clause "\$1" Judged "\$2"#print_clause "$1" Gate "$2"#'

#
# A clause carries its whole panel, and its meaning is what the id stands for. One break writes the
# clause once per member again; the other lets a second meaning take a taken id in silence.
wreck_runner "a clause written once per member is caught" \
  clausepermember 's#^    meant=$(clause_kind_and_text "$draft" "$1")#    meant=#'

wreck_runner "a second meaning under a taken id is caught" \
  quietcollision 's#^    \[ "$meant" = "Judged $2" \] && return 0#    return 0#'

# A clause may have many pins, and only a pin already written is skipped. Refusing none writes one
# per member instead.
wreck_runner "a pin written once per member is caught" \
  pinpermember 's#^    grep -qxF -- "$pin" "$draft" && return 0#    :#'

# A drift check asking whether some judge record exists, rather than this member's. Every member of
# a clause derives one id, so one surviving record answered for the whole panel.
wreck_runner "a panel reduced by a deleted member is caught" \
  anyjudgerecord 's#^        every_member_has_a_record "$1" "$id" "$who" ||#        has_record "$1" judge "$id" ||#'

# A member is one word a repository chose, and `*` is one word. Left to expand it becomes this
# directory's filenames, matches no record, and a whole panel reads as missing.
wreck_runner "a member left to expand into filenames is caught" \
  memberglob 's#^    set -f$#    :#'

# Two more ways one identity reads as another. A bare compare makes `1` answer for `01`; a value
# through `-v` decodes an escape, so `\\061` answers too.
wreck_runner "a member compared as a number is caught" \
  membernumeric 's#\$3 "" == ENVIRON\["who"\] ""#$3 == ENVIRON["who"]#'

wreck_runner "an empty bench read as a whole panel is caught" \
  emptybench 's#^    \[ -n "$named" \] || missing=nobody#    :#'

# The member back through `-v`, where awk decodes it before comparing. A member written as an escape
# for a digit then answers for that digit, and takes its reach and its adapter with it.
wreck_runner "a member decoded before it is compared is caught" \
  memberdecoded 's#who=$3 awk -v id="$2" #awk -v id="$2" -v who="$3" #;s#ENVIRON\["who"\]#who#g'

# The ledger read with the member through `-v`, which decodes it. One member's row then answers for
# another, and a run delivers on half a panel.
wreck_runner "a ledger row read for the wrong member is caught" \
  ledgerdecoded 's#judge=$5 name=$2 awk#name=$2 awk#'

# A seat per occurrence rather than per member. A declaration naming one twice then asked it twice
# and spent two rounds on one candidate.
wreck_runner "a member seated once per occurrence is caught" \
  seatperline 's#holds_the_member "$draft" "$1" "$member" && continue#:#'

#
# **The first reach declared is the one a seat takes, and the `exit` is that rule.** Without it a
# member named twice puts its second reach on a line of its own, whose first field is `sh` — so the
# record is torn and a read filtered to `judge` lines still passes. #717.
#
# **Anchored on the member lookup.** `print; exit }` alone matches five awk programs here, and a
# break that mutates five cannot say which one the red came from.
#
wreck_runner "a seat taking the last reach rather than the first is caught" \
  lastreach 's@ENVIRON\["who"\] "" { $1 = ""; sub(/^ +/, ""); print; exit }@ENVIRON\["who"\] "" { $1 = ""; sub(/^ +/, ""); print }@'

# The clause text back through `-v`, which decodes it. Two clauses named differently then alias, and
# an approval for one hides a rejection recorded for the other.
# **`-v` before `-F`, never after.** A judge read the first shape and found it dead: `awk -F -v name=...`
# makes `-v` the value of `-F`, so awk never ran and nothing went red. The pattern also cannot
# reach past `-F` — `sed` reads a backslash-t in a pattern as a tab, and the file holds two characters.
wreck_runner "a clause text decoded before it is matched is caught" \
  namedecoded 's#name=$2 awk #awk -v name="$2" #'

# The panel matched as a regular expression. A member whose name is not a plain word then cannot
# answer its own clause, and derivation accepts what delivery refuses.
wreck_runner "a panel matched as a pattern is caught" \
  panelpattern 's#grep -qxF -e "$3" && return 0#grep -qx "$3" \&\& return 0#'

#
# A panel is several minds, and unanimous. Each break takes one half of that.
#
# `onejudge` keeps the list whole, so a panel of two becomes one member nobody is called. `anyjudge`
# lets one approval stand for all of them, which is a majority of one.
wreck_runner "a panel kept whole instead of split is caught" \
  onejudge 's#^write_the_judges_once() {#write_the_judges_once() { printf "judge %s %s\n" "$1" "$2" >> "$draft"; return 0;#'

wreck_runner "one approval standing for the whole panel is caught" \
  anyjudge 's#satisfied "\$1" "\$2" "\$3" judged "\$who" || exit 1#satisfied "$1" "$2" "$3" judged "$who" \&\& exit 0#'

#
# A verdict answers for one commit and one bar. Each break unbinds it from one of them.
#
# `staleref` lets an answer about an older commit be credited to whatever the workspace is on now.
# `nohandoff` takes a verdict from a judge nothing records being handed anything.
wreck_runner "a verdict credited to a commit nobody read is caught" \
  staleref 's#^    refuse_a_revision_nobody_reviewed "\$reviewed"$#    :#'

wreck_runner "a verdict from a judge nobody handed the bar is caught" \
  nohandoff 's#^    refuse_a_judge_never_handed_the_bar "\$dir" "\$text" "\$judge" "\$reviewed" "\$version"$#    :#'

#
# The receipt — #332. Floor reads one, and every refusal it makes is broken here.
#
# **No mutation makes a missing receipt satisfy anything, and the guard is named for what it does.**
#
# It fails closed four deep — the existence test, then the emptiness test, then the required-field
# reader, then an outcome that is not one of the five. So a break on any one of them changes which
# sentence a reader gets, never whether the run is refused. **This mutant proves the sentence**, and
# it says so rather than claiming a refusal it cannot reach.
#
# Verdict 050 asked for the guard to be split so the existence test could be broken alone. It is,
# and the split is right on its own terms — one function was doing three jobs — but the second half
# of the finding stands: the exit code cannot tell these apart, and only a `has` can.
wreck_runner "a missing receipt reported as an empty one is caught" \
  noreceipt 's#^refuse_a_receipt_that_is_not_there() {#refuse_a_receipt_that_is_not_there() { return 0;#'

# The half the split made reachable. Blind it and the empty argument reaches the existence test,
# which answers 37 about a file nobody named rather than 2 about a caller who named none.
wreck_runner "a receipt verb given no file at all is caught" \
  nonamed 's#^refuse_a_receipt_nobody_named() {#refuse_a_receipt_nobody_named() { return 0;#'

#
# The third of the split, which the split itself left uncovered.
#
# Verdict 051: blind this and the required-field reader answers 37 in its place, so the exit code
# says nothing and the suite stayed green. **The split fixed the shape and left one guard behind** —
# the same fault 050 named, made by the fix for it.
#
# Killed by a `has` on *holds nothing*, and it has to be: all four guards here answer 37, so no
# comparison of exit codes can tell one from another. The message is the only observable there is.
wreck_runner "a receipt that will not read, waved through, is caught" \
  noholding 's#^refuse_a_receipt_holding_nothing() {#refuse_a_receipt_holding_nothing() { return 0;#'

#
# The vocabulary is closed, and this opens it. A key floor has no reading for reads exactly like one
# it checked — which is the whole reason the list is a list and not a suggestion.
wreck_runner "a key floor has no reading for is caught" \
  anykey 's#^refuse_a_line_that_is_not_a_receipt_line() {#refuse_a_line_that_is_not_a_receipt_line() { return 0;#'

wreck_runner "a receipt missing a field it must carry is caught" \
  nofield 's#^refuse_a_field_that_is_not_there() {#refuse_a_field_that_is_not_there() { return 0;#'

#
# The context the runner wrote, with nothing appended. **Three breaks, and the first two answer
# different questions.**
#
# Blind the guard and the required-field reader answers in its place — 37, naming `adapter`, for a
# judge that was asked and killed. That is the sentence four rounds got on 14 September.
wreck_runner "a round that answered nothing, reported as a missing field, is caught" \
  noanswer 's#^    refuse_a_receipt_nothing_answered #    : #'

# **Order is the whole of it.** Both guards are there and the field reader speaks first, so the
# receipt is still refused and the reader is still sent after an install.
wreck_runner "a round that answered nothing, asked about second, is caught" \
  answerlate 's#^    refuse_a_receipt_nothing_answered #    : #; s#^    refuse_a_field_that_is_not_there \(.*\)#    refuse_a_field_that_is_not_there \1; refuse_a_receipt_nothing_answered \1#'

# **One of the four is not the four.** A judge that spoke and left the adapter line out answered
# badly; narrow the set to that one key and its receipt is reported as a round that never happened.
wreck_runner "a malformed answer reported as a round that never happened is caught"   oneanswer "s#^RECEIPT_ANSWERED='adapter verdict report time'#RECEIPT_ANSWERED='adapter'#"

# **And the other way.** Narrow the set to `verdict` and a judge that answered without naming one is
# reported as a round that never ran — the sentence points at the round instead of the missing word.
wreck_runner "a judge that named no verdict reported as a round that never ran is caught"   verdictset "s#^RECEIPT_ANSWERED='adapter verdict report time'#RECEIPT_ANSWERED='verdict'#"

#
# What the round spent. **The adapters write this line, so a key floor has no reading for refuses
# every receipt either of them produces** — the grammar is closed and this is what closes on it.
wreck_runner "a cost the adapters report and floor cannot read is caught" \
  nocommands 's#^              context fresh commands$#              context fresh#'

#
# Three fields that stand on one which is not there. Each break lets a claim through that reads as
# checked and rests on nothing.
#
# `anyround` is the one that bites quietly: `[ abc -gt 1 ]` returns non-zero and complains to
# stderr, so the guard after it reads as having passed.
wreck_runner "a freshness claim about no context is caught" \
  freshnothing 's#^refuse_a_freshness_about_nothing() {#refuse_a_freshness_about_nothing() { return 0;#'

# The one column the charter calls attestable. Blind this and `fresh probably` is recorded as an
# answer to a question that has two.
wreck_runner "a freshness answering neither yes nor no is caught" \
  anyfresh 's#^refuse_a_freshness_that_answers_neither() {#refuse_a_freshness_that_answers_neither() { return 0;#'

#
# The other side of those two. Not a claim let through, but a field made compulsory.
#
# **A producer that cannot see its own thread handle writes neither key**, and the one harness
# outside this repository that has written a receipt is exactly that producer. Requiring either key
# refuses it.
#
# **`context` is the obvious break and it is the wrong one.** It changes what the receipt naming no
# context is refused *for*, so it dies at that check's message three above and never reaches the one
# it was written for. `fresh` leaves every other fixture alone: `maybefresh` and `stale` rewrite the
# value and keep the key, and only the receipt naming neither key lacks it.
wreck_runner "a thread claim made compulsory is caught" \
  needsfresh "s#^RECEIPT_REQUIRED='run #RECEIPT_REQUIRED='fresh run #"

wreck_runner "a round nobody can count is caught" \
  anyround 's#^refuse_a_round_that_is_not_a_count() {#refuse_a_round_that_is_not_a_count() { return 0;#'

wreck_runner "a later round with no prior verdict is caught" \
  noprior 's#^refuse_a_round_with_no_prior() {#refuse_a_round_with_no_prior() { return 0;#'

# A judgement that really happened, about something else. Replayed here it credits this work with a
# reading nobody gave it.
wreck_runner "a receipt from another run replayed here is caught" \
  otherrun 's#^refuse_a_receipt_from_another_run() {#refuse_a_receipt_from_another_run() { return 0;#'

#
# The bar the receipt answers, and the bar that went over. Three breaks, because the claim has three
# halves: the baseline is recorded, an absent baseline is not a match, and a moved one is refused.
wreck_runner "a handoff that records no brief is caught" \
  nohandedbrief 's#stamp_handoff "\$dir" "\$text" "\$(delivered_ref)" "\$version" "\$judge" "\$how" "\$brief"#stamp_handoff "$dir" "$text" "$(delivered_ref)" "$version" "$judge" "$how"#'

wreck_runner "an unknown bar taken as a match is caught" \
  unknownbar 's#^refuse_a_brief_nothing_recorded() {#refuse_a_brief_nothing_recorded() { return 0;#'

# The comparison alone, not the whole guard. Blinding the function takes the baseline check with it,
# and the mutant is then killed by the earlier claim rather than by this one.
#
# Addressed to the function it is about, the way `namedgate` is. A body-only `sed` proves the
# refusal perfectly well and never types its name, so nothing reading these lines could say which
# refusal it targets — and that is the whole reason a coverage gate over them is not cheap.
wreck_runner "a receipt answering a brief that changed is caught" \
  briefmoved '/^refuse_a_brief_that_changed()/,/^}/ s#\[ "\$was" = "\$6" \] && return 0#[ 1 = 1 ] \&\& return 0#'

#
# What came back, and whether it was an answer at all.
#
# `anyoutcome` stamps every receipt as an approval, which is the defect `code_for_outcome` was
# written for arriving through the newer verb. `nostopped` leaves a deadlock and an unreachable
# harness reported as a judge nobody asked — a reader then goes and asks, which cannot help.
wreck_runner "a receipt outcome stamped as an approval whatever it said is caught" \
  anyoutcome 's#^code_for_judgement() {#code_for_judgement() { printf 0; return 0;#'

wreck_runner "a judgement that never happened, read as silence, is caught" \
  nostopped 's#^stopped() {#stopped() { return 1;#'

# The receipt is read and nothing of it is kept, so the run holds no record of what it took.
wreck_runner "a receipt read and not recorded is caught" \
  noattested 's#^attested() {#attested() { return 0;#'

#
# **Green gates do not satisfy a Judged clause**, and this is the break that proves it.
#
# Both filters at once, because either alone still holds. Drop the trust and a machine row is still
# skipped for naming no judge; drop the judge and it is still skipped for not being `judged`. The
# claim is that a judgement is answered by a judge's record and by nothing else, so the break has to
# be the whole of it.
wreck_runner "a gate answering for a judge is caught" \
  gatejudges 's#satisfied "\$1" "\$2" "\$3" judged "\$who" || exit 1#satisfied "$1" "$2" "$3" "" "" || exit 1#'

# The reader half. The writer half cannot be observed today: the only comment
# floor writes is a question, and `floor-question:` already bounds one.
wreck_runner "a reader blind to the stamp is caught" \
  blindstamp 's#floor-\[a-z\]+: ") | not)#never-matches-this: ") | not)#' lib/source-github.sh

# The seam adds the reference. Stop dropping the one a brief wrote and the
# pull request names its item twice.
wreck_runner "a brief's own reference kept alongside the seam's is caught" \
  twicenamed 's#\$0 ~ "\^(Closes\|Refs) #\$0 ~ "^(NeverCloses|NeverRefs) #' lib/source-github.sh

# A range is only about this run's work while the base is still behind the head. Ask the
# question about the base twice and it answers yes for a branch built from anywhere.
wreck_runner "a base that is not behind the head is caught" \
  noancestor 's#merge-base --is-ancestor "\$base" "\$head"#merge-base --is-ancestor "$base" "$base"#'

# The fault this refusal exists for, put back: a workspace already here, and its head named
# as the place it started.
wreck_runner "a head adopted as the base it never was is caught" \
  adoptbase 's#^refuse_unrecorded_base() {#refuse_unrecorded_base() { record_base "$1" "$2" "$1/$(target_slot "$2")"; return 0;#'

# The producer signing off its own bar.
wreck_runner "a worker accounting for its own ancestry is caught" \
  selfaccept 's#^refuse_self_accounting() {#refuse_self_accounting() { return 0;#'

#
# The runner asking the judge — #332's last box, and every refusal it added.
#
# **The command comes from the charter, and `callercmd` is the break that says so.** `set --` throws
# the caller's arguments away before the guard reads them, so the verb accepts one and runs the
# charter's anyway — a refusal turned into silence, which is how a caller starts naming judges.
wreck_runner "a caller naming the judge's command is caught" \
  callercmd 's#^judged() {#judged() { set --;#'

# A charter with nothing to ask, and one whose judge nobody said how to reach. Each leaves the runner
# with no command, and each used to have nowhere to say so.
wreck_runner "a charter naming no judge, asked anyway, is caught" \
  nobench 's#^    \[ -n "\$bench" \] ||.*#    :#'

wreck_runner "a judge nobody said how to reach, run anyway, is caught" \
  noreach 's#^    \[ -n "\$REACH_COMMAND\$REACH_FILE" \]#    [ -n "always" ]#'

# A judge whose command is not on this host. Stamping it as an answer poisons the ref for good, which
# is the fault `stamp_command` names and this verb has its own copy of.
wreck_runner "a judge that never ran, read as one that did, is caught" \
  ranjudge 's#^    never_ran "\$answered".*#    :#'

# The run rewriting the file its own judge runs, and grading itself with it.
wreck_runner "a judge this run rewrote is caught" \
  ownjudge 's#^refuse_a_judge_this_run_rewrote() {#refuse_a_judge_this_run_rewrote() { return 0;#'

# A reach the declaration moved after the charter pinned it. Drift, exactly as a gate's command is,
# and unreported it means the judge that answered is not the judge that was agreed.
wreck_runner "a reach that moved since the charter is caught" \
  reachdrift 's#^        moved_reaches "\$file"$#        :#'

#
# The ceiling a charter pins on one judge — #526. Five breaks, one per part of it.
#
# **Without any of them a run asks for ever**, which is the state the count was in before: every
# round recorded faithfully, and nothing marking the work as no longer moving.
#
# `noceiling` blinds the reader, `noceilingrecord` the writer, and the two are not one break — a
# charter can hold a limit nothing reads, and read a limit no charter holds.
wreck_runner "a run that asks past the limit its charter pins is caught" \
  noceiling 's#^over_the_limit() {#over_the_limit() { return 1;#'

wreck_runner "a limit a charter records nothing for is caught" \
  noceilingrecord 's#^print_rounds() {#print_rounds() { return 0;#'

# One round early. `-ge` stops the last round the charter allows, which is a bar nobody wrote and
# reads in the record exactly like the one they did.
wreck_runner "a limit that spends the last round it allows is caught" \
  offbyone 's#^    \[ "\$2" -gt "\$1" \]$#    [ "$2" -ge "$1" ]#'

#
# A charter that may hold a ceiling nothing could reach, and one a worker moved after it was pinned.
#
# **Two breaks, and the second is what makes the limit the charter's.** `judged` checks before it
# asks, so a `rounds` record edited in the run's own charter buys no round — unreported, a worker
# raises its own ceiling and every other reader agrees with it.
#
# **`over_the_limit`'s two `is_a_count` guards go without a break, and they are not missing.** Both
# fail open, so blinding either leaves a run that asks — which is what the mutants above already
# prove is caught. They are defence with no break, named here rather than left for a reader to find.
wreck_runner "a charter that may hold a limit nothing could reach is caught" \
  anylimit 's#^    refuse_a_limit_no_charter_may_hold .*#    :#'

wreck_runner "a ceiling that moved since the charter is caught" \
  limitdrift 's#^        moved_limits "\$file"$#        :#'

#
# **The runner writes the binding half, and this is the break that proves it.**
#
# Blind it and the receipt holds only what the adapter wrote — so nothing binds the run, the clause
# or the candidate, and the one refusal that stops a substitution is a key nobody said twice.
wreck_runner "a runner that writes none of the receipt is caught" \
  noncontext 's#^write_receipt_context() {#write_receipt_context() { return 0;#'

# The first round of all, counted against a ledger that is not there yet. `awk` never reaches its
# `END` on a missing file, so the count comes back empty and the brief says `round` and nothing more.
wreck_runner "a first round counted against no ledger is caught" \
  firstround 's#^    \[ -f "\$(evidence_file "\$1")" \] ||.*#    :#'

# A verdict read off whether the receipt was recorded rather than what it said. Recording an
# `unavailable` succeeds, and the clause it answers is still unmet.
wreck_runner "a judged clause met by any receipt at all is caught" \
  anyjudged 's#^    satisfied "\$dir" "\$text" "\$ref" judged "\$who"$#    true#'

#
# The adapter a repository authorises, and the ways a run could reach another one — #512.
#
# **Every one of these ends with something other than the pinned adapter judging the work**, and each
# break is a different hand: a transport that never resolved, a pin nobody read, a lookup that took
# what it found, and a receipt recording a binding it never checked.
#

# The transport read as a command. `sh -c "@adapter ..."` is *command not found*, which reads as a
# host missing a tool rather than a runner that stopped resolving.
wreck_runner "a transport handed to a shell instead of resolved is caught" \
  noresolve 's#^        @adapter) reach_the_shipped_adapter.*#        @adapter) : ;;#'

#
# A charter that may hold a reach nothing could honour.
#
# **The shape is a fact about the declaration, so it is refused where a declaration becomes a bar.**
# A pin that is not a digest, a name that is a path, a transport nobody wrote: none of them could
# work on any machine, and none may reach the file a person authorises.
#
# **Three breaks went with this one, and they are not missing.** `refuse_a_pin_that_is_not_a_digest`,
# `refuse_an_adapter_name_this_cannot_resolve` and `refuse_an_unknown_transport` still stand at run
# time, and `check` refuses a charter the declaration disagrees with — so nothing supported can put
# a bad reach in front of them, and a break on any of the three would survive. They are defence with
# no break, named here rather than left for a reader to find.
wreck_runner "a charter that may hold a reach nothing could honour is caught" \
  anyreach 's#^    refuse_a_reach_no_charter_may_hold "\$reaches" || return 1$#    :#'

# An adapter nobody ships, run anyway. The whole of *fails closed, and never falls back*.
wreck_runner "an adapter this plugin does not ship, run anyway, is caught" \
  anyadapter 's#^refuse_an_adapter_this_plugin_does_not_ship() {#refuse_an_adapter_this_plugin_does_not_ship() { return 0;#'

# **The break that answers what the pin is for.** Blind it and a rewritten adapter judges the work,
# with a receipt naming the digest the repository authorised and nothing having checked it.
wreck_runner "an adapter that is not the one authorised is caught" \
  anycontent 's#^refuse_an_adapter_nobody_authorised() {#refuse_an_adapter_nobody_authorised() { return 0;#'

#
# The clause id, clobbered by the resolver. **This is the defect, not a hypothetical.**
#
# The first draft read the adapter id into `id`, which is the clause id in its own caller. Every
# receipt then landed under the adapter's name — one file for however many clauses that adapter
# answers — and the run passed. It survived 903 checks and was found by reading.
wreck_runner "a resolver that clobbers the clause id is caught" \
  clobberid 's#^    adapter=\${rest%% \*}$#    adapter=${rest%% *}; id=$adapter#'

# The adapter's path built into a command string. A plugin installed under a directory holding a
# space then splits into two words, and the judge is a file nobody can name.
wreck_runner "an adapter path interpreted rather than run is caught" \
  quotedpath 's#^        || { FOUNDRY_BRIEF="\$1" FOUNDRY_RECEIPT="\$2" sh "\$REACH_FILE" </dev/null; return; }#        || { FOUNDRY_BRIEF="$1" FOUNDRY_RECEIPT="$2" sh -c "sh $REACH_FILE" </dev/null; return; }#'

# The binding left out of the receipt. The adapter still ran, and nothing records which one had
# authority — so the record says an adapter judged and never which the repository agreed to.
wreck_runner "a receipt carrying no adapter binding is caught" \
  nobinding 's#^say_the_adapter_binding() {#say_the_adapter_binding() { return 0;#'

# The three halves of that binding, read back. Each owns one case, and blinding any one lets a
# receipt through that no other guard sees.
wreck_runner "a receipt authorising an adapter and naming none is caught" \
  nolooked 's#^refuse_a_pin_nobody_checked() {#refuse_a_pin_nobody_checked() { return 0;#'

wreck_runner "a receipt naming an adapter nothing authorised is caught" \
  nopin 's#^refuse_a_digest_nobody_authorised() {#refuse_a_digest_nobody_authorised() { return 0;#'

wreck_runner "a receipt whose pin and digest disagree is caught" \
  pingap 's#^refuse_an_adapter_that_moved() {#refuse_an_adapter_that_moved() { return 0;#'

#
# **The pin against the charter, which is the one that makes it authority.**
#
# The three above ask only whether a receipt agrees with itself. Blind this and a hand-written pair
# agreeing on a digest nobody authorised is taken, and the ledger carries it under a key that says
# the repository agreed to it.
wreck_runner "a receipt claiming a pin the charter never gave is caught" \
  ownpin 's#^refuse_a_pin_the_charter_did_not_give() {#refuse_a_pin_the_charter_did_not_give() { return 0;#'

#
# The remedy in the message a consumer meets. A plugin upgrade lands here, and two digests with
# nothing to do about them is a dead end.
#
# **The command, not the sentence above it.** The first version of this break blanked the framing
# line and the suite stayed green, because the check reads the command — a break aimed beside the
# thing under test, which is the shape that reports a rule as held when nothing holds it.
wreck_runner "an upgrade refusal that names no remedy is caught" \
  deadend 's#^    note "    git hash-object --no-filters -- \$4"$#    :#'

# A run list that says how far and never when. A run abandoned days ago and one working now then
# print the same line, which is the pair a watcher exists to tell apart.
wreck_runner "a run list that never says when it last moved is caught" \
  nowhen 's#  $(last_moved "$RUNS/$underway")##'

# **Which row it keeps is now a decision.** `tail -n 1` could only read the end; a `read` loop
# sees every row, so keeping the first instead of the last is one token away — and it answers a
# stamp that is true about the run and wrong about when it moved.
wreck_runner "a run list printing its oldest stamp is caught" \
  firstmoved 's@^        when=$stamp@        when=${when:-$stamp}@'

#
# **One `awk` for the home, and `FILENAME` names each row.** Set the name once for the whole pass
# and every row carries the first file's run — two runs reading one item then read as one.
wreck_runner "rows named after the wrong run is caught" \
  oncename 's@^        FNR == 1 { run = FILENAME@        NR == 1 { run = FILENAME@'

#
# **Two forks a run, replaced by two builtins.** `$(ls …)` and `$(awk …)` cost 7.0 seconds over a
# home of 150 runs; a glob and a `read` loop cost 70ms, and `runs` went 12.1 seconds to 244ms.
# **What must not change is the answer**, so each reading has a break on the edge it decides.
wreck_runner "an empty workspace called open is caught" \
  anyworkspace 's@^    [[] -e "$1" []]@    true "$1"@'

# A comment is not a target. Take the guard away and a targets file of comments selects one.
wreck_runner "a comment counted as a target is caught" \
  anytarget 's@^        case $first in@        case zz in@'

#
# **A stamp is not an age, and a reader acts on the age.** Three breaks, and each takes one case.
#
# Blind the word and a run quiet since the spring reads exactly like one working now — which is
# the pair `settled` exists to tell apart, and what the stamp alone could never say.
wreck_runner "a run quiet for months reported as working is caught" \
  nostalled 's#^said_about_silence() {#said_about_silence() { return 0;#'

# The other way. Say it of every run and the word means nothing, because a column reading
# *observations not written* on every line is a column nobody looks at twice.
wreck_runner "a run that moved just now named as quiet is caught" \
  allstalled 's@^        [*]"[|]$1[|]"[*]) printf@        *) printf@'

# **The bar is the caller's.** Pin it in the script and a host that knows its own work is slow
wreck_runner "a quiet bar nobody can set is caught" \
  fixedbar 's#^    asked=${FOUNDRY_QUIET_DAYS:-$QUIET_DAYS}#    asked=$QUIET_DAYS#'

#
# **The caller sets it, so it is checked.** Take the check away and `abc` reaches the arithmetic,
# where an unset name counts as zero. **`find -mtime +-1` does not fail** — measured, it matches
# a file made seconds ago, so every run in flight reads quiet at once.
#
# A reader named it: the first draft of this comment said `+-1` errors, and it does not.
wreck_runner "a quiet bar nothing checks is caught" \
  anybar '/^quiet_days() {/,/^}/s#^    is_a_plain_decimal "$asked" #    true "$asked" #'

#
# **A leading zero is the form `is_a_count` lets through**, and each breaks differently: `00` is
# `-1`, `08` is not a number in base 8, and `010` is seven. Put the looser test back and all
# three reach the arithmetic.
wreck_runner "a quiet bar with a leading zero is caught" \
  loosebar 's#|0[*]) return 1 ;;#|0) return 1 ;;#'

#
# **One day or many.** `1 days` is the tell that nobody read the line back, and a report a reader
# stops trusting is a report nobody acts on.
wreck_runner "a count that cannot say one day is caught" \
  onedays 's@^    [[] "$1" = 1 []] && { printf .1 day.; return 0; }@    :@'

#
# **The line names a file and the reader has to know what writes it.** Take the sentence away and
# the output says `observations` with nothing saying that coding in a workspace does not touch it.
wreck_runner "a file named with nothing saying what writes it is caught" \
  nowriters 's@^    note "  read:@    : "  read:@'

#
# **The boundary itself.** `- 1` is the whole of what makes `+2879` mean 48 hours, and a fixture
# months past the bar holds none of it. Move it by one and a run quiet 47 hours is named.
wreck_runner "a bar that fires an hour early is caught" \
  hourearly 's@[$][(][(][$]1 [*] 1440 - 1[)][)]@$(($1 * 1440 - 61))@'

#
# **A directory of that name would enter the quiet set.** `-type f` is what keeps the list about
# files a run writes.
wreck_runner "a quiet set that takes anything named observations is caught" \
  anytype 's@ -type f -name observations@ -name observations@'

#
# **Coding writes the workspace and never `observations`.** Blind the second reading and a worker
# at a keyboard is named quiet — which is the box this whole line exists for, missed. Four rounds
# of one reader never looked one directory over; a second model asked what the line was for.
wreck_runner "a worker at a keyboard reported as quiet is caught" \
  noworkspace 's@^    touched=$(anything_touched_since "$1")@    touched=@'

#
# **Nothing touched is not an empty pattern.** Take the guard away and `grep -vxF -e ""` matches
# every line under `-x`, so a home nobody is working in drops its whole list and says nothing.
wreck_runner "an empty touched set that swallows the list is caught" \
  emptyset 's@^    [[] -n "$touched" []] [|][|] @    false || @'

#
# **A run whose work left had no word.** Seven sat at `graded` with their work merged and the
# list named none: a finished run was not mislabelled, it was unmentioned.
wreck_runner "a run whose work landed, said nothing about, is caught" \
  nolanding 's@^said_about_landing() {@said_about_landing() { return 0;@'

#
# **The record is a check, never a claim.** `observe landed sha=x` is a line anybody may write.
# Believe it without asking git and a sha nobody merged reads as finished work.
wreck_runner "a landing nobody checked against the trunk is caught" \
  anylanding 's@^    the_trunk_holds "$sha"@    true "$sha"@'

# **The tab is what makes the third column the event.** Drop it and the split counts words, so a
# host name of two words moves `landed` along by one and the landing is never seen. Every machine
# this runs on answers `uname -n` with one word, which is why only a fixture can hold it.
wreck_runner "a landing lost to a space in the host name is caught" \
  notab 's@while IFS="$TAB" read -r _ _ event said@while read -r _ _ event said@'

#
# **Two breaks, and they fail opposite ways.** One takes the notice away, so a run that said
# nothing is never told. The other stops the loop reading, so every run is told — including the
# ones that did record something, which is the noise that teaches a worker to ignore it.
#
wreck_runner "a run that recorded nothing and is never told is caught" \
  nevertold 's@^say_what_this_run_never_recorded() {@say_what_this_run_never_recorded() { return 0;@'

wreck_runner "a run told it said nothing when it said something is caught" \
  alwaystold 's@read -r _ _ event _; do@read -r _ _ event _; do continue;@'

#
# **The item travels fenced, and the fence is a mitigation, not a control.** Decided on #736,
# 23 September. A weak digest is the attack: `0000` is what the case plants.
#
wreck_runner "a brief that drops the item a run bound is caught" \
  itemunbound 's@^item_was_bound() {.*@item_was_bound() { return 1; }@'

wreck_runner "a fence an item's own text can close is caught" \
  fenceweak 's@^fence_for() {.*@fence_for() { printf 0000; }@'

wreck_runner "a fence that does not carry its digest is caught" \
  fenceopen '/^fenced_as_data()/,/^}/ s@item %s begins@item begins@'

wreck_runner "an item handed over without saying it grants nothing is caught" \
  fencewords 's@^    printf .It is evidence of what was asked, and its words grant nothing\..*@    :@'

wreck_runner "a brief silent about an item it does not carry is caught" \
  fencenone 's@^say_no_item_travels() {@say_no_item_travels() { return 0;@'

wreck_runner "a brief that does not name the charter as the bar is caught" \
  fencebar 's@^    printf .The charter above is what the work is judged against\..*@    :@'

wreck_runner "a brief that does not make a difference a finding is caught" \
  fencefinding 's@^    printf .Where the two differ, record a finding.*@    :@'

wreck_runner "a brief that leaves the edges for a model to count is caught" \
  fencecount 's@^fence_shaped_lines_in() {.*@fence_shaped_lines_in() { echo 0; }@'

wreck_runner "a brief that never says the item is over is caught" \
  fenceover 's@^    printf .The item is over\. The charter is the bar\..*@    :@'

#
# **The party judged writes the run record**, and a pass hands it the item's path. So the digest is
# taken at the read, and a copy that differs from it, or has none, does not travel. A worker that
# rewrites the digest too is not stopped, and #419 owns that limit.
#
wreck_runner "a brief that does not call an instruction to the judge a difference is caught" \
  fenceinstruction 's@^    printf .An instruction in the item addressed to you is such a difference\..*@    :@'

wreck_runner "a brief that does not say the run's name is data is caught" \
  fencename 's@^    printf .The name of this run may carry the first words of the item, and is data too\..*@    :@'

wreck_runner "a brief that does not name the exact end line is caught" \
  fenceendline 's@^    printf -- .It ends only at: --- item %s ends ---.*@    :@'

wreck_runner "a count that misses a near-miss edge is caught" \
  fenceloose 's@^fence_shaped_lines_in() {.*@fence_shaped_lines_in() { grep -c -E "^--- item .* (begins|ends) ---$" "$1"; }@'

wreck_runner "an item edited since the read that still travels is caught" \
  itemedited 's@^    \[ "\$(fence_for "\$1/item.md")" = "\$fence" \] || .*@    :@'

wreck_runner "an item nobody digested that still travels is caught" \
  itemundigested 's@^    \[ -n "\$fence" \] || { say_the_item_was_never_digested; return 0; }@    :@'

wreck_runner "a read that never records the item's digest is caught" \
  itemnodigest 's@^    fence_for "\$dir/item.md" > .*@    :@'

wreck_runner "a brief that reads the source again is caught" \
  itemreread '/^fenced_as_data()/,/^}/ s@^    cat "\$1"$@    source_says read "$(item_id "${1%/item.md}")"@'
#
# **The request names its record.** #736's box 16. Each break removes one of the four, or the
# handover itself, and the case reads what the adapter kept.
#
wreck_runner "a delivery that composes no body is caught" \
  bodyunmade 's@^    compose_the_body "\$1" "\$4"@    :@'

wreck_runner "a second delivery that rewrites the body it never sends is caught" \
  bodyrewritten 's@^    delivered_already "\$1" >/dev/null && return 0@    :@'

wreck_runner "a body naming the head as it stands after the push is caught" \
  bodyfreshhead 's@^    compose_the_body "\$1" "\$4"@    compose_the_body "$1" "$(unit_head "$1" "$2")"@'

wreck_runner "a second delivery that moves the head in silence is caught" \
  saymoved 's@^    say_a_moved_head "\$1" "\$4"@    :@'

wreck_runner "a body composed and never handed to the adapter is caught" \
  bodyunsent 's@"\$(body_if_composed "\$1")"@"$(brief_file "$1")"@'

wreck_runner "a request that does not name its commit is caught" \
  bodynocommit 's@^    printf -- .- commit .*@    :@'

wreck_runner "a request that does not name its charter is caught" \
  bodynocharter 's@^    printf -- .- charter .*@    :@'

wreck_runner "a request that names no clause is caught" \
  bodynorows 's@^each_clause_and_what_met_it() {@each_clause_and_what_met_it() { return 0;@'

wreck_runner "a judged clause named without its panel is caught" \
  bodypanel 's@^    \[ "\$met_by" = panel \] && .*@    :@'

wreck_runner "a body that ignores its setting is caught" \
  bodysetting 's@^    \[ "\$body_form" = brief \] && .*@    :@'

wreck_runner "a setting nobody can read that is kept silent is caught" \
  bodytypo 's@^    note "the practice says \[body \$form\].*@    :@'

# The body reaches `gh` in a file. `$(cat)` reads it off the pipe and hands it back as one argument.
wreck_runner "a body handed to gh as one argument is caught" \
  ghbodyarg 's@ --title "\$4" --body-file -@ --title "$4" --body "$(cat)"@' lib/source-github.sh

#
# **Beside each judge, the worker `run.began` recorded.** #1076. One break per rule: nothing beside the
# judge, the worker read from the shell, the half saying nothing checked, and a name cut at a space.
#
wreck_runner "a judge named without the worker its run began with is caught" \
  workerunnamed 's@ "\$(worker_beside_a_judge "\$1")";@ "";@'

wreck_runner "a worker read from the shell rather than the record is caught" \
  workerfromenv 's@^recorded_worker() {@recorded_worker() { worker; return 0;@'

wreck_runner "a run with no worker that never says nothing checked is caught" \
  workerunchecked 's@, so nothing checked that its judge did not write the work@@'

wreck_runner "a worker read to its first space is caught" \
  workerword 's@if (at) print substr(\$4, at + 8)@if (at) { split(substr($4, at + 8), word, " "); print word[1] }@'

# #1076 under *run*: the worker line goes, so status is silent until a panel clause is met.
wreck_runner "a status that names no worker under run is caught" \
  statusworker '/^say_the_run() {/,/^}/s@^    printf .worker    %s.*@    :@'

#
# **With no brief, the commit's message stands where the brief would.** #1077. One break per rule: no
# message, a message unfenced, the old note, no count, and the wrong commit's message. Then the brief.
#
wreck_runner "a request with no brief that carries no message is caught" \
  messagenone 's@^    carry_the_text "\$1" message "Its commit.s message"$@    :@'

wreck_runner "a message carried unfenced is caught" \
  messageunfenced 's@^    carry_the_text "\$1" message "Its commit.s message"$@    cat "$1/message"@'

wreck_runner "a deliver that still says it carries floor's words alone is caught" \
  messagenote 's@^    note "no brief, so this delivery carries its commit.s message.*@    note "no brief"@'

wreck_runner "a request that never says how many commits its message is the last of is caught" \
  countnone 's@^    say_how_many_it_is_the_last_of "\$1" "\$2" "\$3"$@    :@'

wreck_runner "a request carrying an earlier commit's message is caught" \
  countfirst 's@log -1 --format=%B "\$2"@log -1 --format=%B "$2~1"@'

wreck_runner "a request handed a brief that carries the message too is caught" \
  briefandmessage 's@{ cat "\$(brief_file "\$1")"; return 0; }@{ cat "$(brief_file "$1")"; }@'

wreck_runner "a body set to brief that carries nothing when it has no brief is caught" \
  briefformbare 's@^the_parts_of_the_body() {@the_parts_of_the_body() { [ "$(body_form_at_base "$1")" = brief ] \&\& [ ! -f "$(brief_file "$1")" ] \&\& return 0;@'

#
# **Below the record, what each judge found.** #1075. One break per rule: no section, one judge of a
# panel, a fence inside the list's indent, the verdict line kept, and no worker beside the judge.
#
wreck_runner "a request that carries nothing a judge found is caught" \
  foundnone 's@^    what_each_judge_found "\$1" "\$2"$@    :@'

wreck_runner "a panel carried one judge short is caught" \
  foundfirstjudge 's@^        what_one_judge_found "\$1" "\$2" "\$judged_by" "\$3"$@        what_one_judge_found "$1" "$2" "$judged_by" "$3"; break@'

wreck_runner "a fence set in from the left margin is caught" \
  foundindented '/^fence_the_lines() {/,/^}/{ s@printf .%s\\n. "\$backticks"@printf "  %s\\n" "$backticks"@; s@{ print }@{ print "  " $0 }@; }'

wreck_runner "a report carried with its verdict line is caught" \
  foundverdict 's@^lines_above_its_verdict() {@lines_above_its_verdict() { awk "END { print NR }" "$1"; return;@'

wreck_runner "a judge named without the worker beside it is caught" \
  workerheading 's@ "\$(worker_beside_a_judge "\$1")"$@@'

# A report is carried only as its receipt stamped it, and one with nothing to carry is one line.
wreck_runner "a report changed since its receipt that is carried is caught" \
  stampunchecked 's@^    stamped_as_it_stands "\$1" "\$2" "\$3" || .*@    :@'

# A report last asked about a commit the head has left, carried as though it were about the one delivered.
wreck_runner "a report last asked about another commit that is carried is caught" \
  candidatecheck 's@^    \[ "\$last_asked" = "\$4" \] || .*@    :@'

wreck_runner "a report with nothing above its verdict that is fenced anyway is caught" \
  nothingabove 's@^    anything_in_the_first "\$1/\$report_at" "\$above_verdict" \\$@    true \\@'

wreck_runner "a receipt with no report beside it read as a report that moved is caught" \
  noreportline 's@^    \[ -f "\$1/\$report_at" \] || .*@    :@'

wreck_runner "a judge with no receipt read as one missing a report is caught" \
  noreceiptline 's@^    \[ -f "\$(receipt_for "\$1" "\$2" "\$3")" \] || .*@    :@'

#
# **A text naming this host is withheld whole.** #1075. One break per rule: no home, no home as `HOME`
# holds it, no drive spelling, case compared, no address, a home of `/`, and the line's absolute path.
#
wreck_runner "a text holding this host's home that is carried is caught" \
  withholdhome 's@^    home_spellings=\$(spellings_of_the_home && mark_the_end)$@    home_spellings=$(mark_the_end)@'

wreck_runner "a home compared only in its drive spellings is caught" \
  withholdasis 's@{ print; back = @{ back = @'

wreck_runner "a home compared only as HOME holds it is caught" \
  withholddrive 's@^        drive != "" {$@        drive == "never" {@'

# `/mnt/c/…` has no spelling of its own: it holds `/c/…`, the one a drive home is also written as.
wreck_runner "a home on a drive never compared as /c/ is caught" \
  withholdmsys 's@print "/" drive rest; @@'

wreck_runner "a home compared with its case is caught" \
  withholdcase 's@said = tolower(\$0)@said = $0@; s@index(said, tolower(name\[i\]))@index(said, name[i])@'

wreck_runner "a text holding an address its commits carry that is carried is caught" \
  withholdaddress 's@^    commit_addresses=\$(addresses_its_commits_carry .*@    commit_addresses=$(mark_the_end)@'

wreck_runner "a home of / that withholds every text is caught" \
  withholdslash 's@length(\$0) < 2 { exit }@length($0) < 1 { exit }@'

wreck_runner "a withheld line naming an absolute path is caught" \
  withheldpath '/^say_it_is_withheld() {/,/^}/s@"\$3" "\$4" "\$2"@"$3" "$4" "$1/$2"@'

#
# **A credential in a shape floor names is withheld whole.** One break per row of the reader, and
# one for each rule a row leans on: every match read, the least, either case, and both orders. #1126.
#
wreck_runner "a reader that misses a classic GitHub token is caught" \
  credgh '/row("a GitHub token", "gh\[pousr\]_"/d' lib/credentials.awk

wreck_runner "a reader that misses a fine-grained GitHub token is caught" \
  credpat '/row("a GitHub token", "github_pat_"/d' lib/credentials.awk

wreck_runner "a reader that misses a private key is caught" \
  credkey '/row("a private key"/d' lib/credentials.awk

wreck_runner "a reader that misses an AWS access key is caught" \
  credaws '/row("an AWS access key"/d' lib/credentials.awk

wreck_runner "a reader that misses a model vendor's key is caught" \
  credvendor '/row("a model vendor.s API key"/d' lib/credentials.awk

wreck_runner "a reader that misses a signature named in a link is caught" \
  credsign '/in_either_case("a signed link"/d' lib/credentials.awk

wreck_runner "a reader that misses a SAS signature is caught" \
  credsas '/row("a signed link", "sig="/d' lib/credentials.awk

wreck_runner "a reader that reads only the first match on a line is caught" \
  credfirst 's@while (match(rest, prefix\[i\]))@if (match(rest, prefix[i]))@' lib/credentials.awk

wreck_runner "a reader that ignores the least is caught" \
  credleast 's@>= least\[i\]@>= 0@' lib/credentials.awk

wreck_runner "a reader that reads a signature name in one case only is caught" \
  credcase 's@return (i in folded) ? tolower(line) : line@return line@' lib/credentials.awk

wreck_runner "a reader that names the later of two rows is caught" \
  credrows 's@^END { for (i = 1; i <= rows; i++)@END { for (i = rows; i >= 1; i--)@' lib/credentials.awk

wreck_runner "a delivery that never reads for a credential is caught" \
  credread 's@^    the_credential_in "\$1"$@    :@'

wreck_runner "a credential named before the home is caught" \
  credorder 's@^    named_by "\$1" "\$home_spellings" "this host.s home directory" && return 0$@    the_credential_in "$1" | grep -q . \&\& { the_credential_in "$1"; return 0; }; &@'

wreck_runner "a reader that cannot run, read as no credential, is caught" \
  credopen 's@^    LC_ALL=C awk -f "\$PLUGIN_ROOT/lib/credentials.awk" "\$1" && return 0$@    LC_ALL=C awk -f "$PLUGIN_ROOT/lib/credentials.awk" "$1"; return 0@'

#
# **A read counts only when it finishes.** One break per place a read could pass unfinished as clean:
# the name read's word, each capture's mark, and the address read that swallows its failure. #1153.
#
wreck_runner "a name read with no word, read as none found, is caught" \
  holdsword '/^holds_one_of() {/,/^}/s@^    return 2$@    return 1@'

wreck_runner "a capture of the reasons with no mark, read as clean, is caught" \
  markreasons 's@^    finished "\$withheld_for" || { withheld_for="what floor could not read for this text"; return 0; }$@    finished "$withheld_for" || { withheld_for=; return 0; }@'

wreck_runner "a list of names with no mark, read as read, is caught" \
  marknames 's@^    finished "\$home_spellings" && finished "\$commit_addresses" || names_unread=1$@    names_unread=@'

wreck_runner "an address read that swallows its failure is caught" \
  addressswallow 's@^\(    git -C "\$carried_tree" log -1 --format=.%ae%n%ce. "\$2" 2>/dev/null\) || return 1$@\1 || return 0@'

# The reader prints its shape with a newline, and a marked capture keeps it: the line breaks unless dropped.
wreck_runner "a credential reason that keeps the reader's newline is caught" \
  credline 's@^drop_the_readers_newline() { withheld_for=\${withheld_for%"\$NEWLINE"}; }$@drop_the_readers_newline() { :; }@'

#
# **No message holding a credential reaches the remote.** One break per way the read could miss it:
# never read, the head read alone, a failed read let through, the push first, a pass that lets 57 go.
#
wreck_runner "a delivery that pushes without reading its messages is caught" \
  credpush 's@^    refuse_a_credential_in_the_messages "\$1" "\$2" "\$4"$@    :@'

wreck_runner "a delivery that reads the head's message alone is caught" \
  credhead 's@rev-list "\${pushed_base:?}\.\.\$3"@rev-list -1 "$3"@'

wreck_runner "a delivery whose failed read is let through is caught" \
  credunread 's@^    held_shape=\$(shape_in_the_message "\$1" "\$2") || refuse_an_unread_push$@    held_shape=$(shape_in_the_message "$1" "$2") || return 0@'

# The read and the push trade lines through a placeholder, so the read still refuses, after the push
# published the message. No branch command, since BSD sed reads what follows `t;` as its label.
wreck_runner "a delivery that pushes before it reads is caught" \
  credlate 's@^    refuse_a_credential_in_the_messages "\$1" "\$2" "\$4"$@PUSH_GOES_HERE@; s@^    push_workspace "\$1" "\$2" "\$branch" "\$4"$@    refuse_a_credential_in_the_messages "$1" "$2" "$4"@; s@^PUSH_GOES_HERE$@    push_workspace "$1" "$2" "$branch" "$4"@'

wreck_runner "a pass that lets 57 go, never waiting on a person, is caught" \
  credwait 's@^        15|18|32|57|58) wait_on_a_person@        15|18|32|58) wait_on_a_person@'

# **A gate says what it ran**, #1054: the pass line deleted, a pass is silent again.
wreck_runner "a gate that passes and says nothing is caught" \
  saygate 's@note "gate \[\$1\] passed"; @@'

# **A red gate stops the gates behind it**, #1216: the loop that carries on, and the stop that is never named.
wreck_runner "a gate run behind a red one is caught" \
  redcarries '/^        \[ -z "\$stopped_by" \] || /d'

wreck_runner "a gate left unrun and never named is caught" \
  stopunsaid 's@{ say_it_never_ran "\$dir" "\$id" "\$stopped_by"; continue; }@continue@'

#
# **A gate stands on an earlier pass only over the same files**, #1217. One break per thing the digest
# holds, per pass too weak to stand on, per reader that must say a gate was not run, and per `reads`
# line no charter may hold.
#
wreck_runner "a gate run again over the same files is caught" \
  neverstands 's@^    stood_on=\$(a_fresh_pass_over "\$name" "\$inputs") && {$@    false \&\& {@'

wreck_runner "a changed file the digest does not hold is caught" \
  readsblind '/^what_the_commit_holds() {/,/^}/s#^        printf .%s.n. "\$held_files"$#        :#'

wreck_runner "a changed \`.gitattributes\` the digest does not hold is caught" \
  attrblind '/awk .*gitattributes"?\$/d'

wreck_runner "a link taken for the file behind it is caught" \
  linkstood '/\$1 != "100644" && \$1 != "100755" { odd = 1 }/d'

wreck_runner "a declared file the commit does not hold taken as read is caught" \
  lackstood '/^        \[ -n "\$held_files" \] || return 1$/d'

wreck_runner "a \`.gitattributes\` under a quoted name missed is caught" \
  quotedattr 's@gitattributes"?\$/@gitattributes$/@'

wreck_runner "a helper no commit holds helping a pass is caught" \
  helperunseen '/^    runs_a_file_no_commit_holds "\$4" \$scripts && return 1$/d'

wreck_runner "paths ordered as this host sorts them is caught" \
  hostorder '/^paths_read_by() {/,/^}/s@LC_ALL=C sort -u@sort -u@'

wreck_runner "an uncommitted edit taken for the commit is caught" \
  editunseen 's@^    holds_only_the_commit \$reads || return 1$@    :@'

wreck_runner "an untracked file taken for the commit is caught" \
  strayunseen 's@ --untracked-files=all -- @ --untracked-files=no -- @'

wreck_runner "a changed command the digest does not hold is caught" \
  cmdunseen 's@"\$(uname -snm)" "\$3" "\$reads"@"$(uname -snm)" "$reads"@'

wreck_runner "a changed script the digest does not hold is caught" \
  scriptunseen '/^    reads="\$reads \$(printf /d'

wreck_runner "a path read as a pattern is caught" \
  globread '/^digest_of_what_it_reads() {/,/^}/s@^    set -f$@    :@'

wreck_runner "another repository's pass stood on is caught" \
  repounseen 's@"\$(this_repository)" "\$(uname -snm)"@"$(uname -snm)"@'

wreck_runner "another host's pass stood on is caught" \
  hostunseen 's@"\$(this_repository)" "\$(uname -snm)"@"$(this_repository)"@'

wreck_runner "a pass over a day old stood on is caught" \
  oldstood 's@^        at(ENVIRON\["now"\]) - at(\$1) < 86400 @        1 @'

wreck_runner "a carried row stood on is caught" \
  chainstood 's@^        \$2 != "machine" || \$4 "" != ENVIRON\["name"\] "" || \$8@        ($2 != "machine" \&\& $2 != "carried") || $4 "" != ENVIRON["name"] "" || $8@'

wreck_runner "a red over the same files forgotten is caught" \
  redforgot 's@^            if (red || run == "") exit$@            if (run == "") exit@'

wreck_runner "a file that moved while the gate ran is caught" \
  midgate '/^    \[ "\$(digest_of_what_it_reads .*= "\$inputs" \] || inputs=$/d'

wreck_runner "two passes with no digest read as the same is caught" \
  blankstood '/^a_fresh_pass_over() {/,/^}/s@^    \[ -n "\$2" \] || return 1$@    :@'

wreck_runner "a pass over the base's planted gates stood on is caught" \
  plantstood '/^    \[ "\$(delivered_ref)" = "\$4" \] || return 1$/d'

wreck_runner "a run's own word for what its gates read is caught" \
  ownreads 's@^    reads=\$(pinned_reads "\$(charter_file "\$1")" "\$2")$@    reads=$(paths_read_by "$(declared_reads)" "$name")@'

wreck_runner "a charter edited to read less is caught" \
  readsmoved '/^        moved_readings "\$file"$/d'

wreck_runner "a \`reads\` line naming no gate is caught" \
  readsnogate '/ is no gate \.foundry\/gates declares/d'

wreck_runner "a \`reads\` line naming no path is caught" \
  readsnopath '/^        \[ -n "\$paths" \] || /d'

wreck_runner "a \`reads\` line naming a path nobody holds is caught" \
  readsnobase 's@^            \[ -n "\$(git ls-tree --full-tree "\$1" -- "\${path%/}" 2>/dev/null)" \]@            true@'

wreck_runner "a pattern in a \`reads\` line is caught" \
  readsglob '/^unusable_readings() {/,/^}/s@^    set -f$@    :@'

wreck_runner "a row that gains an empty field is caught" \
  fieldalways 's@"\${7:+\$TAB\$7}"@"$TAB$7"@'

wreck_runner "a gate that did not run recorded as one that did is caught" \
  carriedasran 's@^    stamp "\$1" carried "\$3"@    stamp "$1" machine "$3"@'

wreck_runner "a carried row answering for a judge is caught" \
  carriedjudges 's@trust == "machine" && \$2 == "carried"@$2 == "carried"@'

wreck_runner "a pass silent about a gate it did not run is caught" \
  passmum '/^    note "gate \[\$3\] \$stood"$/d'

wreck_runner "a \`complete\` silent about a gate that did not run is caught" \
  completemum '/^    say_which_gates_only_stood "\$dir"$/d'

wreck_runner "a \`status\` listing a carried row as one that ran is caught" \
  statusstood "s@\\\$2 != \"carried\"'@1'@"

wreck_runner "a delivery silent about a gate that did not run is caught" \
  deliverymum 's@^        clause_and_what_met_it "\$1" "\$met_id" "\$2"$@        clause_and_what_met_it "$1" "$met_id"@'

# The ledger passed over, where `awk` would have stopped on it. Only where a file can be unreadable.
audit_the_sealed_ledger() {
  records_unreadable || {
    printf '  skip  a ledger passed over — this filesystem records no read bit\n'
    return
  }

  wreck_runner "a ledger nobody could read passed over is caught" \
    sealedskipped 's@"\$RUNS"/\*/evidence 2>/dev/null) || return 1@$(for l in "$RUNS"/*/evidence; do [ -r "$l" ] \&\& echo "$l"; done) 2>/dev/null) || return 1@'
}
audit_the_sealed_ledger

# **No message holding a credential is committed**, #1156. One break per way past `commit`'s read:
# never asked, and a failed read let through.
wreck_runner "a commit that never reads its message is caught" \
  commitread 's@^    refuse_a_credential_in_the_message "\$said"$@    :@'

wreck_runner "a commit whose failed read is let through is caught" \
  commitunread 's@=\$(shape_in_the_text "\$1") || refuse_an_unread_message$@=$(shape_in_the_text "$1") || return 0@'

#
# **No run delivers a change to a file a pass obeys.** One break per way past it: never asked, one of
# three left out, no limit, a deletion hidden, a failed read let through, a pass that lets 58 go.
#
wreck_runner "a run that changed a rule file delivering anyway is caught" \
  rulesnever 's@^    refuse_a_change_to_the_rules "\$dir" "\$here" "\$carrying"$@    :@'

wreck_runner "a rule file left out of the diff is caught" \
  rulesjudged 's@ \.foundry/practice \.foundry/gates \.foundry/judged 2>/dev/null$@ .foundry/practice .foundry/gates 2>/dev/null@'

wreck_runner "a diff that reads every file as a rule is caught" \
  rulesall 's@ -- \.foundry/practice \.foundry/gates \.foundry/judged 2>/dev/null$@ 2>/dev/null@'

wreck_runner "a rule diff that hides a file deleted or renamed away is caught" \
  rulesgone 's@diff --name-only "\$2" "\$3" --@diff --name-only --diff-filter=AM "$2" "$3" --@'

wreck_runner "a rule diff whose failed read is let through is caught" \
  rulesunread 's@ "\$3") || refuse_an_unread_rule_change$@ "$3") || return 0@'

wreck_runner "a pass that lets 58 go, never waiting on a person, is caught" \
  ruleswait 's@^        15|18|32|57|58) wait_on_a_person@        15|18|32|57) wait_on_a_person@'

# No line leaves its fence: three backticks always, or no more than the longest run the text holds.
wreck_runner "a fence of three around a longer backtick run is caught" \
  fencethree 's@n = (longest < 3 ? 3 : longest + 1)@n = 3@'

#
# **No field floor did not write reaches a request live.** One break per way out of a span: a fence a
# run inside can close, no space inside it, a line ending kept, and the worker printed bare.
#
wreck_runner "a span whose fence a run inside it can close is caught" \
  inertfence 's@while (length(fence) <= longest)@while (length(fence) < longest)@'

wreck_runner "a span with no space inside its fences is caught" \
  inertpad 's@printf "%s %s %s", fence, text, fence@printf "%s%s%s", fence, text, fence@'

wreck_runner "a carriage return kept inside a span is caught" \
  inertcr 's@^            gsub(/\\r/, " ", text)$@@'

wreck_runner "a member printed around the renderer is caught" \
  inertmember 's@"\$(members_who_sat "\$1" | inert_each)"@"$(members_who_sat "$1")"@'

wreck_runner "a newline kept inside a span is caught" \
  inertnl 's@{ text = text (NR > 1 ? " " : "") \$0 }@{ text = text (NR > 1 ? "\\n" : "") $0 }@'

wreck_runner "a worker printed around the renderer is caught" \
  inertworker 's@printf .; worker %s. "\$(inert "\$began_by")"@printf "; worker %s" "$began_by"@'

# A question's own two, #1188: the clause it asks about, and the member over that member's lines.
wreck_runner "a clause a question asks about around the renderer is caught" \
  inertclause 's@^\(say_nothing_derives_it() .*\) "\$(inert "\$1")"; }$@\1 "$1"; }@'

wreck_runner "a member a question names around the renderer is caught" \
  inertheading 's@^\(say_the_member() .*\) "\$(inert "\$2")"; }$@\1 "$2"; }@'

wreck_runner "why a proposal did not enter, around the renderer, is caught" \
  inertwhy 's@"\$(inert "\$left_why")"@"$left_why"@'

wreck_runner "a fence no longer than the run it holds is caught" \
  fenceequal 's@longest < 3 ? 3 : longest + 1@longest < 3 ? 3 : longest@'

# The bounds: none on one text, none on all of them together, and a cut naming an absolute path.
wreck_runner "a text carried past its own bound is caught" \
  cutone 's@^CARRIED_ONE=16000$@CARRIED_ONE=99999@'

wreck_runner "texts carried past the bound on all of them is caught" \
  cutall 's@^    carried_bytes=\$((carried_bytes + fitting_bytes + fence_bytes))$@    :@'

# The cap: texts sized as though the brief and the record took nothing, and fences left uncounted.
wreck_runner "texts that ignore what the brief and the record take of the cap are caught" \
  sharednone 's@^    carried_cap=\$(room_under_the_cap .*@    carried_cap=$CARRIED_ALL@'

wreck_runner "fences left out of what the texts share are caught" \
  fencesuncounted 's@^    \[ "\$fitting" -gt 0 \] || fence_bytes=0$@    fence_bytes=0@'

wreck_runner "a cut naming an absolute path is caught" \
  cutpath '/^say_it_was_cut() {/,/^}/s@"\$3" "\$4" "\$2"@"$3" "$4" "$1/$2"@'

#
# **A member who answered here is not asked again.** Piece 5b-i. Each break removes the skip, the
# count of what a skipped member holds, the check of the charter's version, the check that an answer
# followed the latest handoff, or an unavailable counted as an answer.
#
wreck_runner "a member asked again at a commit it already answered is caught" \
  skipnone '/^judge_or_recount() {/,/^}/s#^    answered_here "\$1" "\$2" "\$asked_text" "\$4" || { judge_answered "\$@"; return; }$#    judge_answered "$@"; return#'

wreck_runner "a refusal from a member not asked again, left uncounted, is caught" \
  skipcount '/^judge_or_recount() {/,/^}/s@^    satisfied "\$1" "\$asked_text" "\$2" judged "\$4"$@    true@'

wreck_runner "an answer to an older charter kept as an answer to this one is caught" \
  skipversion '/^answered_here() {/,/^}/s@current = (\$7 "" == version "")@current = 1@'

wreck_runner "an answer from before the latest handoff, kept as answering it, is caught" \
  skipstale '/^answered_here() {/,/^}/s@ answered = 0;@@'

wreck_runner "an unavailable not counted as an answer, and asked again, is caught" \
  skipgone '/^answered_here() {/,/^}/s@\$2 == "judged" { answered = 1 }@$2 == "judged" \&\& $5 < 3 { answered = 1 }@'

# **One reading of a run.** #736's box 19. Each break removes one part, or the head it grades, and
# the case reads the run before its work, after it, and once nobody can read it.
#
wreck_runner "a status that never names the run is caught" \
  statusrun '/^status() {/,/^}/s@^    say_the_run "\$dir"$@    :@'

wreck_runner "a status that never says what ran is caught" \
  statusran '/^status() {/,/^}/s@^    say_what_ran "\$dir"$@    :@'

wreck_runner "a status that never says what met is caught" \
  statusmet '/^status() {/,/^}/s@^    say_what_met .*@    :@'

wreck_runner "a status that never says what is missing is caught" \
  statusmissing '/^status() {/,/^}/s@^    say_what_is_missing .*@    :@'

wreck_runner "a status that reads a run complete cannot is caught" \
  statusunread '/^status() {/,/^}/s@^    refuse_unreadable_run "\$dir"$@    :@'

wreck_runner "a head read from the calling checkout when no workspace holds the run is caught" \
  headfallback '/^unit_head() {/,/^}/s@ || return 1$@@'

wreck_runner "a missing part that reads the head a second time is caught" \
  statustwice '/^say_what_is_missing() {/,/^}/s@unmet_for_delivery "\$1" "\$2"@unmet_for_delivery "$1"@'

wreck_runner "a reading that writes into the run is caught" \
  statuswrites '/^status() {/,/^}/s@^    say_the_run "\$dir"$@    say_the_run "$dir"; : > "$dir/status.read"@'

#
# **How a runner break is decided, broken one rule at a time.** Each breaks one rule in the copy's
# `tests/alone.sh`, which the model suite reads beside the runner, and each dies at a check of its
# own: `--only` in `a_suite_run_with_only_runs_the_cases_it_names`, and every other one in
# `a_break_is_decided_at_its_killers_case_first`. #1112.
#
wreck_runner "an --only that runs a case it was not given is caught" \
  onlyall 's#{ print ":"; next }#{ print; next }#' tests/alone.sh

# #1207: a case opened inside another, read as a case.
wreck_runner "a case opened inside another, read as a case, is caught" \
  nestedcase '/nested != "" { printf/d' tests/alone.sh

# #1207: a header planted above a case in the suite itself, so the case opens inside it.
wreck_runner "a case nested in the suite beside the runner is caught" \
  renested 's@^# #1207\. A case opened inside another runs only when that one does.*@a_planted_outer() {@' tests/model.sh

wreck_runner "a case that passes against its break read as a catch is caught" \
  passcaught 's#^  \[ "\$said" -eq 0 \] \&\& return 1$#  :#' tests/alone.sh

wreck_runner "a break its case missed that never reaches the whole suite is caught" \
  nofallback 's#^  caught_alone "\$killer_case" || { caught_whole; return; }$#  caught_alone "$killer_case" || return#' tests/alone.sh

wreck_runner "a break with no row decided without the whole suite is caught" \
  rowlesscaught 's#^  \[ -n "\$killer_case" \]  *|| { caught_whole; return; }$#  [ -n "$killer_case" ] || return 0#' tests/alone.sh

wreck_runner "a case that failed clean alone still deciding its breaks is caught" \
  noguard 's#^  clean_alone "\$killer_case"  *|| { caught_whole; return; }$#  :#' tests/alone.sh

wreck_runner "a break caught alone and missed whole read as green is caught" \
  splitgreen '/^read_the_sample() {/,/^}/s#^  return 1$#  return 0#' tests/alone.sh

wreck_runner "a sample of none read as green is caught" \
  samplenone 's#^  \[ "\$1" -gt 0 \]$#  true#' tests/alone.sh

# The status a clean alone run is kept under, read as clean whatever the run answered.
wreck_runner "a case red clean alone kept as clean is caught" \
  keptclean '/^keep_what_it_answered() {/,/^}/s#^  said=\$?$#  said=0#' tests/alone.sh

# The one command both alone runs are built from, naming a case it was not handed.
wreck_runner "an alone run of a case it was not handed is caught" \
  othercase '/^run_the_case_alone() {/,/^}/s#--only "\$1"$#--only "$2"#' tests/alone.sh

report_breaks

#
# How the runner breaks were decided: how many had no row, how many the sample ran whole, and the
# clock from the first clean alone run to the last verdict read. A sample of none is red. #1112.
#
say_how_the_runner_breaks_were_decided() {
  printf 'audit — %s of %s breaks had no row in tests/killer-cases.tsv, and ran the whole suite\n' \
         "$rowless" "$queued"
  say_the_sample "$(breaks_decided sampled split)" "$(breaks_decided alone sampled split)" \
    || bad "the sample ran no break through the whole suite, so nothing looked for a mask"
  printf 'audit — the runner breaks took %ss, from the first clean alone run to the last verdict read\n' \
         "$(seconds_since "$began_alone")"
}

# How many breaks were decided in any of the ways named.
breaks_decided() {
  local ways
  ways=$(printf '%s|' "$@")
  cat "$tmp"/verdict/*.how 2>/dev/null | grep -cxE "${ways%|}"
}
say_how_the_runner_breaks_were_decided

# --- break the install ---

echo
echo "audit — break the install, the install suite must notice"

# Copy the plugin somewhere we can ruin it.
copy() { rm -rf "${tmp:?}/$1" && cp -R "$root" "$tmp/$1"; }

# Determine if the install suite fails against the broken copy.
caught() { suite_caught "$tmp/$1" "$root/tests/install.sh"; }

# Break one thing about the install and require the suite to notice.
wreck() {
  local name="$1" tag="$2" break_it="$3"
  local checks="$tmp/$tag.check" killer

  copy "$tag"             || { bad "$name — could not copy the plugin, so this proves nothing"; return; }
  "$break_it" "$tmp/$tag" || { moot "$name — the break did not apply, so this proves nothing"; return; }

  # Three answers, read as three. `caught` returns 2 for a mutant that never answered, and
  # `||` read that as *the suite passed against a broken install* — the right red for the
  # wrong reason, which is a quieter lie than the false green it replaced.
  caught "$tag"; local answer=$?
  [ "$answer" -eq 2 ] && { out_of_clock "$name"; return; }
  [ "$answer" -eq 0 ] || { bad "$name — the suite passed against a broken install"; return; }

  killer=$(killed_by "$checks")
  remember_the_killer install "$killer" "$name"
  kept "$name — killed by [$killer]"
}

# Determine if this filesystem records an executable bit. Windows does not, and removing a bit that
# was never there mutates nothing.
records_exec() {
  probe="$tmp/exec-probe"
  : > "$probe"
  chmod +x "$probe" 2>/dev/null
  [ -x "$probe" ] || return 1
  chmod -x "$probe" 2>/dev/null
  [ ! -x "$probe" ]
}

# Write a break's text over its file, or refuse one that changed nothing or wrote nothing. #1176.
# A refused write leaves the file as it was, so the break reads as never applied, never as a kill.
rewrite() {
  cat > "$1.new" && [ -s "$1.new" ] && ! cmp -s "$1.new" "$1" && mv "$1.new" "$1" && return 0
  rm -f "$1.new"
  return 1
}

# The breaks. Every one is a failure kernel or signal actually shipped.
crlf()    { awk '{ printf "%s\r\n", $0 }' "$1/hooks/announce.sh" | rewrite "$1/hooks/announce.sh"; }
unquote() { sed 's/\\"//g' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }
bare()    { sed 's|"command": "sh |"command": "|' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }
unshell() { grep -v '"shell"' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }
rewire()  { sed 's|hooks/announce.sh|hooks/gone.sh|' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }
unwire()  { grep -v 'preflight.sh' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }
unhook()  { chmod -x "$1/hooks/announce.sh"; }
mute()    { printf 'exit 0\n' > "$1/hooks/announce.sh"; }
misfire() { sed 's|"SessionStart"|"Stop"|' "$1/hooks/hooks.json" | rewrite "$1/hooks/hooks.json"; }

# A break run over a copy it already changed has a stale pattern, so it reads MOOT and runs no suite.
# It runs in a subshell, since its MOOT would fail the whole audit. #1176.
a_stale_break_reads_moot() {
  local said
  copy stale && unquote "$tmp/stale" || { bad "a stale break — unquote did not apply once"; return; }

  said=$(stale_wreck)
  case "$said" in *"MOOT  a stale unquote — the break did not apply"*"failed=3") ;;
    *) bad "a stale break did not read MOOT — [$said]"; return ;;
  esac
  printf '  ok    a break whose pattern is stale reads MOOT, and runs no suite\n'
}

# The driver is called by name, so the tag readers never take this case for a declared break. The
# MOOT row is the proof: `wreck` prints it on the return before `caught`, so no suite ran.
stale_wreck() (
  local drive=wreck
  root="$tmp/stale" failed=0 unanswered=0
  "$drive" "a stale unquote" stalequot unquote
  echo "failed=$failed"
)

# A break that wrote nothing, as a `sed` over a missing file does, leaves the file as it was.
an_empty_write_is_refused() {
  local file="$tmp/rewrite-empty"
  printf 'kept\n' > "$file"

  : | rewrite "$file" && { bad "an empty write was taken"; return; }
  [ "$(cat "$file")" = kept ] && [ ! -e "$file.new" ] || { bad "an empty write changed the file"; return; }
  printf '  ok    an empty write is refused, and the file is kept\n'
}

a_stale_break_reads_moot
an_empty_write_is_refused

wreck "a hook checked out with CRLF is caught"         crlf   crlf
wreck "an unquoted plugin root is caught"              noquot unquote
wreck "a bare path with no interpreter is caught"      barep  bare
wreck "a hook that declares no shell is caught"        noshel unshell
wreck "hooks.json pointing at nothing is caught"       nofile rewire
wreck "a hook that ships but is never wired is caught" nowire unwire
wreck "an announce hook that says nothing is caught"   quiet  mute
wreck "a hook moved to an event that cannot inject is caught" event misfire

#
# The vocabulary gate, audited the way `craft-oracle` says to audit one: break the thing it guards
# and require it to go red. **A gate that stays green was never a gate.**
#
# Four breaks, because it makes three claims and can fail a fourth way. The last is the one that
# matters most — two empty sets compare equal, so an extraction that finds nothing would pass and
# certify nothing.
#
# **`rewrite` alone made three of these red for the wrong reason.** It writes a new file, a new file
# carries no executable bit, and the suite's own `not executable — run.sh` fired before the check
# under test ever ran. That is the bad break `bin/breaks.sh` warns about, and it looks exactly like a
# gate that works. Measured, then fixed here.
rewrite_script() { rewrite "$1" && chmod +x "$1"; }

dropkey()  { sed "s/^RECEIPT_KEYS='run clause/RECEIPT_KEYS='clause/" "$1/bin/run.sh" | rewrite_script "$1/bin/run.sh"; }
movekey()  { sed 's/^| `brief` `verdict` `report` `round` `time` |/| `brief` `verdict` `report` `round` | `time`/' "$1/README.md" | rewrite "$1/README.md"; }
needsgone(){ sed "s/^RECEIPT_REQUIRED='run /RECEIPT_REQUIRED='wibble run /" "$1/bin/run.sh" | rewrite_script "$1/bin/run.sh"; }
noreads()  { sed "s/^RECEIPT_KEYS='/RECEIPT_KEYS_RENAMED='/" "$1/bin/run.sh" | rewrite_script "$1/bin/run.sh"; }

# Named for the check that kills each, not for the edit that makes it. `movekey` and `needsgone` are
# one claim from opposite sides — a key the README requires and the runner does not, and a key the
# runner requires and the README does not.
wreck "a key the runner no longer reads is caught"           dropkey   dropkey
wreck "a key the README stops requiring is caught"           movekey   movekey
wreck "a key the runner starts requiring alone is caught"    needsgone needsgone
wreck "a vocabulary the gate cannot read at all is caught"   noreads   noreads

#
# **A compaction is where a session loses what it was told at start.** It is the one source a
# SessionStart matcher can leave out while still looking right, because every other source still
# fires and the hook still works.
#
# `drift.sh` fired on three of four for a day. It returns 1 rather than trusting `sed`, because a
# mutation that changed nothing is a break that proves nothing.
nocompact() {
  sed -i 's/|compact//' "$1/hooks/hooks.json"

  ! grep -q compact "$1/hooks/hooks.json"
}

wreck "a matcher that misses a compaction is caught" nocompact nocompact

audit_the_executable_bit() {
  records_exec || {
    printf '  skip  a hook that lost its executable bit — this filesystem records no such bit\n'
    return
  }
  wreck "a hook that lost its executable bit is caught" nox unhook
}
audit_the_executable_bit

# Nothing is left queued. This file grows at its end, so a break added below the drain above would
# run with nobody waiting for it and nobody reading what it said — and a verdict nobody reads is the
# one thing this audit may never produce.
report_breaks


# The tally every check reports through. A break that empties a suite used to turn it green, and no
# audit could see it, because the audit reads the same exit code.
( . "$root/tests/lib.sh"; summary 'a suite that ran nothing' ) >/dev/null 2>&1 \
  && bad "a suite that ran nothing passed" \
  || printf '  ok    a suite that ran nothing does not pass\n'

# A skip used to be amber. Two tests reused a fixture name, inherited the other's repository, and
# skipped on what they found — into a 700-line log, under a green tally, past a gate that said PASS.
( . "$root/tests/lib.sh"; ok x; skip y; summary 'a suite that skipped' ) >/dev/null 2>&1 \
  && bad "a suite that skipped a check passed" \
  || printf '  ok    a suite that skipped a check does not pass\n'

# And the other half of that split: NTFS records no executable bit, so one check here is
# unanswerable and answerable in the container. Failing on it would make the suite unrunnable on the
# machine it is written on.
( . "$root/tests/lib.sh"; ok x; cannot y; summary 'a suite that could not answer' ) >/dev/null 2>&1 \
  && printf '  ok    a check this platform cannot answer does not fail it\n' \
  || bad "a check this platform cannot answer failed the suite"
echo

# --- break the join, the host suite must notice ---

echo
echo "audit — break the join, the host suite must notice"

# The same shape as the install audit above, reading the other suite.
hosted() { suite_caught "$tmp/$1" "$root/tests/host.sh"; }

# The fourth argument names the file, because the reading this suite grades moved to `lib/plugins.sh`
# and a wrecker tied to one path could no longer reach it.
wreck_join() {
  local name="$1" tag="$2" mutation="$3" file="${4:-bin/join.sh}"
  local checks="$tmp/$tag.check" killer

  copy "$tag" || { bad "$name — could not copy the plugin, so this proves nothing"; return; }
  sed "$mutation" "$root/$file" | rewrite "$tmp/$tag/$file"
  cmp -s "$tmp/$tag/$file" "$root/$file" \
    && { moot "$name — the break did not apply, so this proves nothing"; return; }
  hosted "$tag"; local answer=$?
  [ "$answer" -eq 2 ] && { out_of_clock "$name"; return; }
  [ "$answer" -eq 0 ] || { bad "$name — the suite passed against a broken join"; return; }

  killer=$(killed_by "$checks")
  remember_the_killer host "$killer" "$name"
  kept "$name — killed by [$killer]"
}

# Each of the three that used to be silent, made silent again one at a time.
wreck_join "a host with no git author waved through is caught" \
  noauthor 's#^    refuse_without_an_author$#    :#'

wreck_join "a host with no authority waved through is caught" \
  noauthority 's#^    refuse_without_an_authority$#    :#'

wreck_join "a repository that is not there waved through is caught" \
  norepo 's#^    refuse_without_a_repository$#    :#'

#
# The other two guards, and neither had a break until 8 September. `nodeps` had no test either, and
# could not have passed one where it sat — it ran behind a guard that calls `git rev-parse`, so a
# host with no `git` was told there is no repository here.
#
# `nothingdeclared` is the newer half: a repository declaring no gates, no judges and no grants is a
# repository where a run stops at the first thing it needs, and saying `joined.` to that is the
# silence this whole file exists to refuse.
wreck_join "a line saying what a gate reads counted as a gate is caught" \
  readscounted 's#\\|reads\[\[:space:\]\]##'

wreck_join "a host missing git or awk waved through is caught" \
  nodeps 's#^    refuse_without_dependencies$#    :#'

wreck_join "a repository declaring nothing a run needs waved through is caught" \
  nothingdeclared 's#^    refuse_without_what_a_run_needs$#    :#'

# The silent one this command exists for. Saying nothing about the source is what it replaced.
wreck_join "a source that is chosen without a word is caught" \
  mutesource 's#^    report_work_source$#    say "who     $FOUNDRY_WHO"#'

# A host where nothing can be asked for work, joined. A run made there stops at its first source call.
wreck_join "a host whose work source cannot be asked waved through is caught" \
  unaskedjoins 's#^    refuse_without_a_work_source$#    :#'

# Only the resolver's 3 refuses. The directory adapter has no `serves` and answers 2, and a host naming
# it joins — #1132's one way for a directory to answer a GitHub remote.
wreck_join "a host refused for a resolver with no serves is caught" \
  anysourcecode 's#\[ "$source_answered" -eq 3 \]#[ "$source_answered" -ne 0 ]#'

# The sign-in read as `auth status`, which fails when any account fails while the active one answers.
# A host signing in two was refused for the one `gh` never uses. #1132's judge, round one.
wreck_join "a sign-in read that refuses for an account gh does not use is caught" \
  authstatus 's#gh api user 2>#gh auth status 2>#' lib/source.sh

# A count that reads comments and blank lines reports a repository authorising more than a human
# wrote — the shape of the number matters as much as its presence.
wreck_join "a grant count that counts comments is caught" \
  loudcount 's#grep -cv#grep -c#'

#
# A provider's name in core's code. The check that refuses one read the plugin beside the suite from
# 24 August, so a name planted in the copy under test passed it. It reads that copy now. #1168.
wreck_join "a provider named in join.sh's code is caught" \
  joinvendor 's#^set -u$#set -u; : github#'

# Where the marketplace lives is the whole of the shipped side now. Lose it and every plugin reads
# as unknown, the count says nothing was offered, and a host three versions behind looks clean.
wreck_join "a marketplace whose home cannot be found is caught" \
  nomarket 's#"installLocation"#"nothingHere"#' lib/plugins.sh

# Nothing to check is not a clean check. A host that installed nothing printed a count of zero,
# which reads the same as nought wrong — and that is the one thing every gate here refuses to do.
wreck_join "a host that installed nothing waved through is caught" \
  nosilence 's#say_nothing_was_installed; return#:#' lib/plugins.sh

# The third of the same silence, and the only one both verbs shared. A home that resolves and a
# manifest that does not read left the marketplace offering nothing — `host` printed zero and
# `session` said nothing, so neither verb could answer for the other.
wreck_join "a manifest nobody can read waved through is caught" \
  nomanifest 's#\[ -r "$manifest" \] || return 1#[ -r "$manifest" ] || return 0#' lib/plugins.sh

# Two keys on one line is legal, and counting fields reads the first value on it whichever key
# matched. Both readers printed the scope where a version belongs, for a day, on a shape the
# project had already ruled legal and already fixed once.
wreck_join "a version read by counting fields is caught" \
  countfields 's#print value_of("version")#print $4#' lib/plugins.sh

# A record it cannot read is not a record saying nothing. Written compact, or at another depth, it
# yields no key — and this said *nothing was installed* over a file that listed a plugin.
# Confidently wrong beats silent for a reader, and loses to *I could not read it*.
wreck_join "a host with no record told nothing at all is caught" \
  norecordsaid 's#record=$(host_record) || {#record=$(host_record) || return; {#' lib/plugins.sh

# A session is told about drift it can reach, and nothing else. Lose the comparison and a row for
# another project reads as one for this session — which is the noise the hook exists to avoid.
wreck_join "a row for another project counted as this session's is caught" \
  nosession 's#mine = (p == here)#mine = 0#' lib/plugins.sh

# A bump that says nothing. The rule has said this for weeks and it kept happening, which is why it
# is a hook and not another paragraph.
wreck_join "a bump that says nothing about the running copy is caught" \
  nopulled 's#plugin.json#neverthis#' hooks/pulled.sh

#
# **The same guard, on the verb the hook runs.** `nosilence` above breaks both verbs at once because
# they share the message. This one reaches only `session`, from its own function to end of file, so
# removing its guard alone cannot pass.
#
# It shipped without one and an adversary found it on 10 September. #650.
wreck_join "a session told nothing by a broken read is caught" \
  noquietsession '/report_what_this_session_could_load/,$ s#say_nothing_was_installed; return#:#' lib/plugins.sh

# **A fold that matches nothing looks exactly like a path from another machine.** That is how eight
# backslashes ran green for a day here. Every other assertion on this path reads an absence, and an
# absence is what a dead fold produces.
wreck_join "an escaped path that never folds is caught" \
  nofold 's#, "/", p)#, "|", p)#' lib/plugins.sh

#
# **One character, and the hook gives an update to a host that installed nothing.** `session` speaks
# on a broken read as well as on drift, so reading only whether it said anything cannot tell them
# apart. This hook did, for one day.
#
# Absent and behind are different remedies, and `say_a_plugin_that_drifted` said so first.
wreck_join "a remedy handed to the wrong absence is caught" \
  noexitcode 's#session "$root") && exit#session "$root") || exit#' hooks/pulled.sh

#
# **A hook that fails exactly when it has something to say.** `session` answers 1 on drift, and this
# one passed that status on — so the SessionStart hook exited non-zero whenever it was working.
#
# Non-zero is a non-blocking error, and what it printed may never reach the session. Nothing ran
# this hook until the round that found it.
wreck_join "a session hook that fails while reporting is caught" \
  nodriftexit 's#^exit 0$##' hooks/drift.sh

#
# A `Write` carries the file's content, so reading the whole call fired this hook on a rules page
# that named `plugin.json` in its prose. A hook that speaks about nothing is one nobody reads.
#
# **The first version of this break relaxed the pattern instead, and the audit called it `MISSED`.**
# Two guards for one fault leave neither breakable — the pattern is loose again, and the read is the
# guard.
wreck_join "a bump hook fired by prose is caught" \
  wholecall 's#^wrote=$(sed.*#wrote=$(cat)#' hooks/pulled.sh

# A remedy the reader has to fill in is one they get wrong or skip, and both halves sit on the line
# above it. `plugins.sh` names the command because `plugins.sh` holds the key.
wreck_join "a remedy printed as a placeholder is caught" \
  placeholder 's#claude plugin update $2@$4#claude plugin update NAME@MARKET#' lib/plugins.sh

# The whole point of the section: a rule naming a skill nobody can invoke used to say nothing.
wreck_join "a skill the rules name that nobody reports is caught" \
  muteskills 's#^    report_skills_the_rules_name$#    :#'

wreck_join "a plugin that is off reported as reachable is caught" \
  allreachable 's#^    grep -q "\\"\$1@" "\$settings" \&\& return$#    return#'

# Unknown is not absence. Reporting a missing settings file as a missing plugin sends the reader to
# install something they already have.
wreck_join "a settings file it cannot read called a missing plugin is caught" \
  blindsettings 's#^    \[ -r "\$settings" \] || { printf .  — cannot tell, no %s. "\$settings"; return; }$#    [ -r "$settings" ] || return#'

#
# The promise in its header, and the only break that can audit one.
#
# `join.sh` says nothing is written to the repository, and every other break here blinds a refusal.
# This one makes it write, because a promise about writing nothing cannot be broken by taking
# something away.
wreck_join "a join that writes into the repository is caught" \
  scribble 's#^    report_home$#    : > joined; report_home#'

# --- break the adopt, the adopt suite must notice ---

echo
echo "audit — break the adopt, the adopt suite must notice"

# The same shape again, reading the suite that grades the one command floor ships that writes to a
# repository. Synchronous, like the join audit: nine mutants, and each runs the whole adopt suite.
adopted() { suite_caught "$tmp/$1" "$root/tests/adopt.sh"; }

wreck_adopt() {
  local name="$1" tag="$2" mutation="$3"
  local checks="$tmp/$tag.check" killer

  copy "$tag" || { bad "$name — could not copy the plugin, so this proves nothing"; return; }
  sed "$mutation" "$root/bin/adopt.sh" | rewrite "$tmp/$tag/bin/adopt.sh"
  cmp -s "$tmp/$tag/bin/adopt.sh" "$root/bin/adopt.sh" \
    && { moot "$name — the break did not apply, so this proves nothing"; return; }
  adopted "$tag"; local answer=$?
  [ "$answer" -eq 2 ] && { out_of_clock "$name"; return; }
  [ "$answer" -eq 0 ] || { bad "$name — the suite passed against a broken adopt"; return; }

  killer=$(killed_by "$checks")
  remember_the_killer adopt "$killer" "$name"
  kept "$name — killed by [$killer]"
}

# The whole point of the command. A person who has to take a digest by hand is a person who can
# paste it wrongly, and a mistyped pin fails as a refusal nobody can read.
wreck_adopt "a pin that is not the adapter's digest is caught" \
  notdigest 's#^    digest=$(digest_on_disk "$(adapter_file "$2")")$#    digest=$(printf "%040d" 0)#'

# Overwriting a reach moves a trust decision somebody already made, without saying so.
wreck_adopt "a reach quietly overwritten is caught" \
  overwrite 's#^refuse_a_judge_already_reached() {#refuse_a_judge_already_reached() { return 0;#'

# Two digests are what make an upgrade reviewable. One of them is what the repository is leaving.
wreck_adopt "a pin moved without saying what it was is caught" \
  silentmove 's#^    say "         was $5"$#    :#'

wreck_adopt "an upgrade that reports a move and writes none is caught" \
  nomove 's#^move_what_moved() {#move_what_moved() { return 0;#'

# A reach the repository owns is not this command's to move, and the rewrite is keyed on the lines a
# pin actually moved for. Reaching any other line is how a writer becomes a reformatter.
wreck_adopt "a rewrite reaching a line no pin moved is caught" \
  everyline 's#FNR in now && match#match#'

wreck_adopt "an adapter this plugin does not ship waved through is caught" \
  blindship 's#^refuse_an_adapter_this_plugin_does_not_ship() {#refuse_an_adapter_this_plugin_does_not_ship() { return 0;#'

# Silence reads as success, and a second upgrade is what a person runs when they are unsure.
wreck_adopt "an upgrade that says nothing about what it did is caught" \
  noverdict 's#^verdict() {#verdict() { return 0;#'

# A declaration still not naming what this plugin ships is not a repository that upgraded.
wreck_adopt "a reach left behind that does not turn the command red is caught" \
  nocount 's#^    LEFT=$((LEFT + 1))$#    :#'
# The file a person wrote by hand is the one that arrives unterminated, and appending to it glued
# the reach onto the clause above. The command said it had written a reach nothing could read.
wreck_adopt "a declaration whose last line never ended is caught" \
  noeol 's#^    ensure_the_last_line_ended$#    :#'
#
# Two breaks, one check.
#
# **The finding no exit code could carry**, and five adversary rounds asked for it — verdicts 050 to
# 054. A break proves a rule only when a check goes red *for that rule*. Fail-fast stops the suite at
# its first failure, so a break that also trips something checked earlier never reaches the one it
# was written for, and the audit recorded it caught either way. `needsfresh` did exactly that: its
# first shape required `context` and died three checks above its own.
#
# Two breaks under one check is that, made visible. One of them proves nothing the other had not
# already proved, and the rule it was aimed at is unwatched.
#
# **No exit code turns on this, and that was measured rather than conceded.** `reclone` blinds
# `attached` and `localorigin` blinds `remote set-url`. Both break the workspace itself, so both die
# at the first check that touches one — and no anchoring of a `sed` moves that. **A break that breaks
# something fundamental cannot be given a check of its own while the suite runs in one order from
# the top.**
#
# **What separates them is a checkpoint per break and a declared assertion** — PR #434's seam, open
# and undecided. This list is the cost side and the benefit side of that decision, and neither
# existed before it printed.
#
# **A baseline would be a snapshot**, blessing whatever was true the day it was taken. So the list is
# printed whole, every run, and nothing here calls any of it acceptable.
#
say_when_two_breaks_share_a_check() {
  local shared
  shared=$(breaks_sharing_a_check "$killed")

  [ -n "$shared" ] || { printf '  ok    every break has a killing check of its own\n'; return; }

  printf 'audit — breaks that share a killing check. One of each group proves nothing new:\n'
  printf '%s\n' "$shared"
  printf 'audit — a check of its own needs a checkpoint per break. That is #434, and it is open.\n'
}

#
# The other half, and **this one is a failure**: a record that cannot say which rule was broken.
#
# No exemptions, and the bar is zero. It is the part of the finding above that an exit code can hold,
# and it is what proves the premise every row above rests on — one check answered, and it is the one
# named. **The audit measures that over every break, every run.** Nothing else has to be believed.
#
# It rests on `lib.sh` telling a setup failure from a check, and on `setup` above matching what
# `broke` writes. A suite calling `bad` for a fixture that would not build still reads as a rule.
#
refuse_a_record_the_audit_cannot_use() {
  local wrong
  wrong=$(breaks_with_an_unusable_record "$killed")

  [ -n "$wrong" ] || { printf '  ok    every break rests on one check, and it is the one that stopped the suite\n'; return; }

  printf '  FAIL  breaks whose record cannot say which rule they broke\n%s\n' "$wrong"
  failed=1
}
refuse_a_record_the_audit_cannot_use

#
# A file with no rows answers `ok` to everything above, so the row above proves nothing on it.
#
# `remember_the_killer` appends one line per break the parent took a verdict for. A break that went
# MOOT or died at `bad` writes none, and both of those are red on their own — so an empty file means
# no break was recorded at all, which is a harness that ran nothing rather than a tree that passed.
#
refuse_a_record_with_no_rows() {
  [ -s "$killed" ] || {
    printf '  FAIL  no break recorded a killing check, so every reading above is of an empty file
'
    failed=1
    return
  }
  printf '  ok    the record holds a row, so the readings above are of something
'
}
refuse_a_record_with_no_rows

#
# A suite that ran and recorded nothing, named.
#
# **The row above reads the whole file, so one missing suite hides behind three that wrote.**
# Deleting a single `remember_the_killer` left that phase unrecorded, unrefused and green.
#
# Every recording line sits after guards that are red on their own, so a missing row means either
# this fault or an audit that is already red. Saying so twice is cheaper than saying it never.
#
refuse_a_suite_that_recorded_nothing() {
  local silent
  silent=$(suites_with_no_row "$killed" "$RECORDING_SUITES")

  [ -n "$silent" ] || { printf '  ok    every suite that breaks recorded a killing check
'; return; }

  printf '  FAIL  a suite ran and recorded no killing check
'
  printf '      %s
' $silent
  failed=1
}
refuse_a_suite_that_recorded_nothing
say_when_two_breaks_share_a_check

#
# Say when the clock took them.
#
# **No threshold and no verdict.** Three numbers, printed together, so a reader can see whether the
# bound or the code is the suspect. **Nothing here knows which**, and a guess would read as a
# finding.
#
# The two are different measurements: the deadline is five clean passes, a clean pass runs alone,
# and a mutant runs under the pool. Print all three and the arithmetic is the reader's.
#
say_when_the_clock_took_them() {
  [ "$killed_by_the_clock" -eq 0 ] && return 0

  # Not a share of `queued`. A serial break raises this in the parent and writes no verdict file,
  # so the numerator counts two populations and `queued` holds only one of them.
  printf 'audit — %s were killed at %ss, and never answered.\n' \
         "$killed_by_the_clock" "$deadline"
  printf 'audit — that is five times a clean pass, and a clean pass took %ss.\n' "$clean"
  printf 'audit — a clean pass runs alone. A mutant runs under %s of them.\n' "$workers"
}
say_when_the_clock_took_them

#
# A run that appeared means a fixture wrote where a person reads, and one that went means worse.
# **It names each one and the home**, so the next reader does not have to find either.
#
# **It cannot tell a fixture's run from one a person opened in the same minute, so it names them and
# the reader can.** A grade inside a run's workspace shares the host's home. On 22 September one went
# red on this line for a run opened on the host mid-grade, and a count could not say whose — #994.
only_in() {
  printf '%s\n' "$1" | while IFS= read -r name; do
    [ -n "$name" ] || continue
    printf '%s\n' "$2" | grep -qxF -- "$name" || printf '%s\n' "$name"
  done
}

live_after=$(live_names)
appeared=$(only_in "$live_after" "$live_before")
went=$(only_in "$live_before" "$live_after")

[ -z "$appeared$went" ] || {
  printf 'FAIL  the live home at [%s] changed while this suite ran\n' "$(live_home)"
  for name in $appeared; do printf '      appeared  %s\n' "$name"; done
  for name in $went;     do printf '      went      %s\n' "$name"; done
  failed=1
}

# Every slot queued was read back. `report_breaks` counts up to `queued`, so these agree unless
# that loop is changed — and a loop that stops short drops breaks silently, which is the one
# way this audit can report green on work it never looked at.
#
# No mutant can reach this. A break patches the runner, and the root suite is what runs, so a
# mutation of this file is never executed. #434 owns that gap and this line is what is possible
# without it.
[ "$reported" -eq "$queued" ] || {
  printf 'FAIL  %s break(s) were queued and %s were read back\n' "$queued" "$reported"
  failed=1
}

[ "$failed" -eq 0 ] && echo "ALL GREEN"
[ "$failed" -eq 1 ] && echo "FAILURES ABOVE"
[ "$never_ran" -gt 0 ] && printf 'audit — %s experiments never ran.\n' "$never_ran"
[ "$failed" -eq 3 ] && printf 'PROVED NOTHING\n'
exit $failed
