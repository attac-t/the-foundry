# floor

> Where work happens.

A **run** is one attempt at one work item. It lives outside every repository it will change.

---

## Why it sits outside

Working memory used to live in the repo being changed. That breaks three ways.

| Case | Before | Now |
|---|---|---|
| Work spans two repos | Two memory folders, no shared record | One run, one record |
| The target is read-only | Nowhere to write | The run is not in the target |
| Two attempts, one branch name | They collide | Two runs, two ids |

---

## Before the first run, on a host that never had one

**Every command below runs from this plugin's own directory**, wherever the marketplace installed
it. From a checkout of the repository that is `plugins/floor`.

```bash
cd plugins/floor        # or wherever this plugin is installed
sh bin/join.sh
```

It reports, and refuses when a run started here would stop at the first thing it needs. Nothing is
installed and nothing is written to the repository. `adopt.sh`, below, is the one command here that
does write to one.

Six things stood between a clean machine and a working system, and three were silent when wrong: no
`gh` swapped the work source without a word, no git identity fails later at commit, and no
`FOUNDRY_WHO` records an authority nobody granted. Each now names itself.

```
home    /home/you/.foundry
        derived from HOME. Set FOUNDRY_HOME to put it elsewhere.
who     you@example.com
source  GitHub
grants  2 in .foundry/practice
gates   1 in .foundry/gates
judges  1 in .foundry/judged
skill   kernel:craft-sh
style   kernel:craftsman
skill   signal:economy  — NOT enabled on this host
joined.
```

The host's half is above the line, the repository's below it. Neither is written into the other,
and this command writes neither.

A rule that names a skill is the declaration — there is no second list. `shell.md` says *invoke
`kernel:craft-sh` before the first character*, and on a host where kernel is off that rule does
nothing and says nothing. Now it says.

Exit 1 is something the host must supply. **A work source nothing can ask is one**: on a GitHub
remote, no `gh` or a `gh` that cannot answer. The `source` line says what is missing, in `gh`'s own
words when it said any.

Exit 3 is not a repository this can join. **Exit 4 is a repository declaring none of the three a run
needs** — no gates and `authorise` stops, no judges and `judged` stops, no grants and `deliver` stops.
It says `not joined.` and names nothing else, because the skills and plugins it reports stop nothing.

## Adopting a judge

`.foundry/judged` says who answers what no command can, and how the runner reaches them. Writing that
line by hand means taking a digest by hand, and a mistyped pin fails as a refusal nobody can read.

```bash
cd /path/to/the-repository-adopting-a-judge
sh /path/to/floor/bin/adopt.sh adopt codex:adversary codex
```

**Run it from the repository that is adopting**, by the plugin's full path. It writes to whatever
repository the working directory is in, so running it from inside this plugin declares a judge
here. It refuses that now and says so, but the full path is what a reader needs either way.

One line lands in `.foundry/judged`:

```
reach  codex:adversary  @adapter codex ad39b8d163d8589fba3797d62eca45ac6e2c55f8
```

The last field is `git hash-object --no-filters` of the adapter this plugin ships. **Nothing is
staged, committed or pushed.** The pin is the repository's trust decision, so a person reads the
change and commits it.

**It writes the reach and not the clause.** A reach says how a judge is asked. A clause says what
must be judged, and no command can guess a repository into wanting one — so this prints the line only
a person can mean and leaves it to them.

Install a new plugin and every repository pinned to the old adapter refuses at 40 until it commits
the new digest. One command carries it across:

```bash
sh bin/adopt.sh upgrade
```

```
  moved  codex:adversary
         was ad39b8d163d8589fba3797d62eca45ac6e2c55f8
         now 3c0d9f1b6a2e47d85f19c0b3e7a4d61c82f5039e
moved 1 pin(s) in /repo/.foundry/judged. Nothing is staged and nothing is committed.
```

| | |
|---|---|
| moves | every `@adapter` reach whose adapter this plugin ships |
| leaves | `@custom` and bare-command reaches, byte for byte |
| leaves | a reach naming an adapter this plugin does not ship — and goes red |
| writes | a digest, and never a tag, a version or a range |

**A third script, and the subject is the reason.** `join.sh` joins a host and writes nothing here.
`run.sh` runs one attempt at one item. Neither subject is the repository itself, and this one's is.

**A run may not do either.** The declaration is pinned to the base like every other source a bar
comes from, so a run that edited it is refused at 7 before any judge is asked.

Exit 1 is something the repository must settle. Exit 2 is a verb or a name this does not take. Exit 3
is no repository, or a declaration it cannot read.

## From a clone to a delivery

**Four of these are required. The rest answer questions you may not have.**

```bash
sh bin/run.sh new "Ship the gift card flow"
sh bin/run.sh charter derive                         # without one, `open` refuses
sh bin/run.sh targets add https://github.com/acme/api.git main
sh bin/run.sh open                                   # prints the workspace
```

**Then `evidence record` writes to the ledger, and not before.** It wants a workspace holding the
target, so a run that skipped `open` is refused — and the refusal names `open`, not the step above
it that is really missing.

Eleven verbs, in this order, and a standing practice answers for two of them.

```bash
sh bin/run.sh new "Ship the gift card flow"          # a run, and this checkout points at it
sh bin/run.sh source read 7                          # the item's own words, if a source can answer
sh bin/run.sh source kind
sh bin/run.sh observed gate.finished
sh bin/run.sh observe gate.finished result=pass unit=01
sh bin/run.sh aside "a worktree is not a safe place to grade"
sh bin/run.sh reconcile
sh bin/run.sh charter derive                         # the bar, pinned at the base commit
sh bin/run.sh policy authorize https://github.com/acme/api.git
sh bin/run.sh policy merge-to https://github.com/acme/api.git
sh bin/run.sh policy closes                          # a person read the item's list, and it is met
sh bin/run.sh targets add https://github.com/acme/api.git main
sh bin/run.sh authorise                              # refuses, or says who must answer what
sh bin/run.sh open                                   # prints the workspace — the work happens there

# ... a worker commits in the workspace ...

sh bin/run.sh gates                                  # the gates the charter pins, up to the first red one
sh bin/run.sh status                                 # the run, what ran, what met its bar, what is missing
sh bin/run.sh complete                               # may this run deliver? 15 names what is missing
sh bin/run.sh policy deliver-to https://github.com/acme/api.git
sh bin/run.sh policy closes
sh bin/run.sh deliver "Gift card flow"               # push, then tell the source where it is
```

The two `policy` lines are a human granting this run one repository, once. A `.foundry/practice`
that already names it grants the same thing standing, and then the run reaches `open` with nothing
asked at all.

**Every verb refuses on its own and can be run again.** That is what lets a resumed run re-enter
anywhere, and it is why nothing here runs the eleven for you.

Two need a host. `source read` needs a work source that can answer. On a GitHub remote that is `gh`,
and with none it refuses at 20 and names it. `deliver` needs credentials to push, and says so at
exit 19.

A machine with `sh`, `awk` and `git` runs every verb here. **What a gate command needs is the
charter's, not floor's** — a gate may reach for anything. A host without it refuses at 21, and so
does one that has it and cannot run it. `gates` names the command rather than recording a failure
that poisons the ref.

---

## Two skills

`floor:brief` — the five shapes a human surface takes. Work, change, update, decision, closure.

A delivery carries a body now, and this says what belongs in one. `deliver` names it when handed
none.

**A human surface is a decision interface.** It says what becomes true, why it matters, what a
person must judge, and where the evidence is. The run record holds how the work was done.

`floor:host` — take a machine that has Docker to a host that answers.

The clone, the image, the sign-ins, the plugins and the calls that prove it. **`join.sh` above says
what a host still owes; this says how it stopped owing it.**

**A host that starts is not a host that carries Foundry.** The skill's step 6 says so, and says
which half of it nobody has driven.

## Every verb

```bash
sh bin/run.sh new "Ship the gift card flow"
sh bin/run.sh path
sh bin/run.sh home
sh bin/run.sh runs
sh bin/run.sh settled
sh bin/run.sh bootstrap
sh bin/run.sh targets
sh bin/run.sh targets add https://github.com/acme/api.git main
sh bin/run.sh policy
sh bin/run.sh policy authorize https://github.com/acme/api.git
sh bin/run.sh charter
sh bin/run.sh charter derive
sh bin/run.sh charter check
sh bin/run.sh charter shape
sh bin/run.sh evidence
sh bin/run.sh evidence record tests ./check
sh bin/run.sh evidence handed "the interface is understandable" "A Reviewer" "a harness" 4e1f9c
sh bin/run.sh evidence verdict "the interface is understandable" "A Reviewer" approve "read in two minutes" 4e1f9c
sh bin/run.sh evidence receipt ./judgement-receipt
sh bin/run.sh gates
sh bin/run.sh judged
sh bin/run.sh status
sh bin/run.sh source read 7
sh bin/run.sh claim 7
sh bin/run.sh release 7
sh bin/run.sh offer
sh bin/run.sh pass
sh bin/run.sh source publish work/gift-cards "Gift card flow"
sh bin/run.sh source ask authorisation tests "May this clause exist? …"
sh bin/run.sh source receive authorisation tests
sh bin/run.sh charter introduce Decided "pricing copy signed off"
sh bin/run.sh authorise
sh bin/run.sh open
sh bin/run.sh commit "Add the gift card table"
sh bin/run.sh aside "the pricing copy reads oddly, and this run cannot fix it"
sh bin/run.sh observe gate.finished name=tests result=0
sh bin/run.sh observed gate.finished
sh bin/run.sh reconcile
sh bin/run.sh reconcile accept 9c5e6cf "cherry-picked from the abandoned run"
sh bin/run.sh complete
sh bin/run.sh policy deliver-to https://github.com/acme/api.git
sh bin/run.sh deliver "Gift card flow"
sh bin/run.sh policy merge-to https://github.com/acme/api.git
sh bin/run.sh merge
```

`new` makes a run and points this checkout at it. `path` prints the active run, or exits 1.

**Making a run changes nothing in any repository.** Allowing that is a later gate.

---

## Where a run lives

```
${FOUNDRY_HOME:-$HOME/.foundry}/runs/<date>-<slug>-<short id>/
├── item.md            what someone wants, and advisory targets
├── item.digest        item.md's git digest, taken when `source read` wrote it
├── source             which item this run reads — one line, and never a provider
├── kind               what the source says this work is — absent when it said nothing
├── bootstrap          the repo Foundry was invoked from — 0 or 1
├── authority          who selected this work item, and when
├── evidence           one line per gate that ran, tab-separated
├── charter            the bar — one clause, one pin and one command per line
├── delivery           the branch this run pushed, the commit it pushed, and where it landed
├── brief              what `deliver` was handed — absent when it was handed none
├── message            the delivered commit's message — kept when `deliver` was handed no brief
├── body               the brief or that message, then what floor recorded, then what each judge found
├── substitutions      files graded as the base wrote them — absent when the run changed no gate
├── judged/            what `judged` asked each judge, and what came back — one pair per clause
├── shaped/            who sat, the bar each member read, and each attempt's brief and what it printed
├── observations       what happened, one line each, and nothing granted by any of it
├── pass.alive         the time a pass at work last beat, and its beat — absent when no pass is at work
├── claim.holder       the name this run's claim goes under, kept when the run moves
├── asides             what this run could not act on — written by `aside`, read by nothing
├── id                 this run's name, so a copied directory still knows it
├── gates-tree/        the tree a substituted gate was graded in — absent unless one was
├── reconcile-tree/    where `reconcile` reads another delivery — absent unless it ran
├── memory/            working.md, blueprint.md, spec.md, adr/
├── planning/          scratch space for planning
└── units/
    └── 01/
        ├── memory/
        ├── targets    authoritative
        ├── selection  what was selected, frozen at authorisation
        └── workspace/ one isolated checkout per selected target
```

The short id is the first free slot. It says nothing about the work, and exists only to stop two
runs from one title on one day landing in one directory.

**A name is never minted twice.** Every run reserves its slot under `policy/`, which outlives the
run directory — so deleting a run frees nothing, and the second run in a day can land on `0001` with
no `0000` in sight.

Reserving on the first grant was not enough. A run that authorised nothing gave its name back, the
same base minted the same id and the same clause id, and a later run derived an earlier one's
question byte for byte — so an answer left where it outlives a run would match the wrong one. Grants
had the milder form of the same defect first: a reclaimed slot handed the next run an allowlist
nobody granted it.

The evidence ledger needs no such care. It lives inside the run and is deleted with it. A later run
may stand on a pass it holds, and says so: see **What a gate reads**. Deleting the run ends that too.

`units/` holds one unit today, and the level was there from the first run. **The reason given for it
was wrong.** Adding it later would not have moved a path in any adapter, because an adapter is handed
an item id, a question id or a branch and never a directory inside the run — measured across all
three, which hold none.

What the level actually buys is the directory shape. A second unit's files land at `units/02/` with
nothing above them moving. **It does not buy the call sites:** `units/01` is written literally in five
places in `run.sh`, and `01` is stamped as the evidence ledger's unit column in two more. A second
unit is seven edits in core, and there is no verb that makes one.

`planning/` is scratch space, and deliberately **not** called a workspace. Workspace is a seam in
RFC-001 with no written contract, this directory holds no checkout, and naming a thing after a
contract that does not exist is the mistake the word `seam` was added to stop. Planning must never
write to a target, and nothing enforces that yet because nothing here reads one.

---

### What the record answers without floor

Measured on one completed run, read with `cat` and `ls` and nothing else. **Five of six facts come
back. The sixth is recoverable, and the run names where to look.**

| Fact | Answered | |
|---|---|---|
| which item, and its words | yes | `source`, `item.md` |
| what the bar was | yes | `charter` |
| whether each clause was met | yes | `evidence` |
| which commit was graded | yes | `evidence`, field six |
| who said this run may deliver | no | it is in the target's `.foundry/practice` |
| whether what shipped is what was graded | yes | `delivery`, field two |

**No derived id is load-bearing.** `evidence` names a clause by its label, never by the number the
charter computes. A reader matches `gates` to `gates`, so nothing has to be recomputed to be read.

**The one gap is recoverable.** A standing grant lives in the target repository, and `bootstrap`
names the exact commit to read it at. That needs git, which is a different question — RFC-001 owns
it.

**The sixth used to fail.** `delivery` held a branch and a URL, so a reader could not tell whether
what shipped was what was graded — the exact rule `merge` refuses on. It holds the pushed commit now,
and `evidence` holds the graded one. Comparing them needs no floor and no network.

So the record is readable without floor, and self-contained but for two facts it points at. The
second is a `carried` row's: it names the run and the commit where its gate last ran.

**A record written before this holds two fields**, and says so by having nothing in the middle. It is
read, never refused — a run that delivered under the old shape still answers, and answers *unknown*
rather than guessing.

### What a forged record survives

Reading it is one question. **Believing it is another**, and the record is plain files held by whoever
made them. Measured the same way — `git` and `cat`, no floor.

| A forger writes | Caught | By what |
|---|---|---|
| a laxer bar | yes | `charter` pins a blob, and `git rev-parse <commit>:<path>` disagrees |
| a clause the bar never held | yes | a label in `evidence` with no `clause` line in `charter` |
| a commit that does not exist | yes | `git cat-file -e` — not a commit in this repository |
| a passing exit code on a failing gate | **no** | nothing binds an exit code to an execution |
| who said this run may deliver | **no** | `authority` is a line the run wrote about itself |

**Three of five, and the two survivors are one defect**: a fact the run wrote about itself, with no
counterpart outside the run directory. Every catch works for the opposite reason — the record names a
commit, a blob or a label the forger does not hold alone.

**Re-running is not reading.** A `Gate` clause can be re-derived at the delivered ref by anyone with a
shell. A `Judged` or `Decided` clause cannot, because a person's yes has no second run.

This is a boundary, not a plan. #337 owns it.

### Checking a record you did not make

You need the record, `git`, and a clone of the repository `bootstrap` names. No floor.

**1. The bar is the one that was pinned.** Every `pin` line in `charter` names a repository, a
commit, a path and a blob.

```sh
git rev-parse <commit>:<path>          # must equal the blob on the pin line
```

A mismatch means the bar was swapped after the run read it.

**2. The bar and the evidence name the same clauses.**

```sh
awk '$1=="clause"{print $4}' charter | sort -u
cut -f4 evidence | sort -u
```

A label in `evidence` alone was invented. A label in `charter` alone was never answered.

**3. The graded commit is real, and it is the one that shipped.**

```sh
cut -f6 evidence                       # graded
cut -d' ' -f2 delivery                 # shipped
git cat-file -e <graded>               # and it is a commit in this repository
```

**4. Re-run what can be re-run.** `charter`'s `gate` line holds the command. Check out the graded
commit, run it **from the repository root**, and compare its exit code to field five of `evidence`.

**Read `substitutions` before you believe a mismatch.** A run that changed a file its own gates run
is graded with the base's copy of that file, so re-running at the graded ref runs something else.
Each line names the base commit and the path. **Every line is checkable:**

```sh
git diff <base> <graded> -- <path>          # empty means the substitution was invented
```

An absent file claims nothing was substituted, and a forger gains nothing by deleting it — check 4
still contradicts them.

**What none of it proves.** Check 4 is the only one that reaches an exit code, and it reaches one
only for a `machine` clause. A `judged` or `human` clause has no second run, because a person's yes
cannot be re-derived. Read those as unanchored — and read `authority` the same way, since it is a
line the run wrote about itself.

**Measured, not asserted.** An honest record passes all four. A record with a swapped pin and an
invented clause fails checks 1 and 2, before check 4 is even reached.

---

## Targets

A target says **where work starts**. It never says what the work produced.

| Field | Means |
|---|---|
| `repo` | a portable identity, derived from git, credentials removed |
| `ref` | the base ref the unit starts from |

```
target    = where work starts
delivery  = what work produced
```

A branch, a commit or a pull request is delivery. None of it belongs here.

### A repository identity has to survive the trip

A run is meant to move to another machine. So a target may hold no local path, ever:

| Remote | Identity |
|---|---|
| `https://tok3n:x@github.com/acme/api.git` | `https://github.com/acme/api.git` — credentials stripped |
| `git@github.com:acme/api.git` | kept as-is; `git@` is an ssh login, not a credential |
| `C:/repos/api`, `/home/me/api`, `file://…` | **refused** — not portable |
| anything holding a space, a newline or a `..` segment | **refused** — not storable |

A host with no dot in it is a Windows drive letter, which is why `C:/repos/api` cannot pass as
scp-style. When no portable identity can be derived, floor records nothing and says so — it never
writes a path instead.

**Storable is a second question, and it is about the line, not the repository.** Every identity is
one whole line in a file that `grep -Fxq` reads back. A newline in one is therefore two entries: the
allowlist matched on the first and the unit recorded the second, so one grant fetched a repository
nobody authorised. A `..` segment deceives differently — git resolves it, so the line clones one
repository while reading as another in a file whose whole job is being read. Both are refused.

Source-relative names come later, with the work-source adapter. There is nothing for them to be
relative to yet.

### The bootstrap target is optional

**Zero or one per run.** Invoking Foundry inside a repository is the human act that makes that
repository a target. Starting from a central work source, a bare CLI call, or a remote runner later
is equally valid and records none. Absence is an answer, so `bootstrap` exits 1 rather than failing.

A work-source repository never becomes the bootstrap target because an item came from it.

### Two levels, and they are not equal

| Level | Where | Authority |
|---|---|---|
| work-item targets | `item.md` | **advisory** — anyone who can file an item can write them |
| unit targets | `units/NN/targets` | **authoritative** |

Nothing moves one into the other. Naming a repository in `item.md` grants nothing at all — the
allowlist below decides, and `policy authorize` is the only thing that writes to it.

Authoritative targets sit under the unit because a workspace belongs to a unit and targets belong to
a workspace. One unit ships, the level is already there, and the seven sites naming it are above.

---

## The allowlist

**Authorised is not selected.** The allowlist says what a run *may* reach. `units/NN/targets` says
what it *does* reach. `targets add` needs both, and neither implies the other.

```
${FOUNDRY_HOME:-$HOME/.foundry}/policy/runs/<run id>/targets
```

One allowlist per run. A grant for one run authorises nothing in the next, so a run that went wrong
cannot leave a wider reach behind it.

| | |
|---|---|
| the file | what is authorised — read it to know |
| `policy authorize` | the only thing that authorises — nothing else writes here |

The bootstrap target is authorised without a grant. It is the repository a human invoked Foundry
inside, which is the same act. It is **never copied** into the grants file: a copy is a second place
the truth lives, and the two drift the first time a run is edited by hand.

A run with no bootstrap starts authorised for nothing.

### The selection is checked every time it is read

`targets add` guarded the write. Nothing guarded the read, so a line put into `units/NN/targets` by
hand was selected all the same — and every charter clause is graded against every selected target, so
that edit changes what the run answers for. Re-deriving the charter cannot catch it: the charter did
not move, the selection did.

Reading the selection now refuses it — exit 5 — unless every line is a repo and a ref, and every
repo is authorised. It refuses rather than skipping the line, because a run carrying on against a
selection nobody chose is the failure this exists to make loud.

**A line removed by hand is still invisible.** The file is the only record of what was selected, so
nothing can tell a deletion from a selection that never happened. Catching that needs the set written
down at the moment it is fixed, which belongs to the authorisation stage.

### What this is not

**It is not a security boundary.** Grants live outside the run directory, and that buys nothing
against a hostile worker: a worker holding a shell as the same user can edit the grants file
directly, and no arrangement of files on that user's disk can stop it.

Half the allowlist is not out there anyway. The bootstrap entry is read from `<run>/bootstrap`,
inside the run — so "outside the run directory" describes where grants are kept, and nothing more.

What it buys is that **no accident widens authority**. Nothing derives a grant. No command grants as
a side effect of doing something else. Granting is one named command and nothing else reaches it —
which stops an accident, not a worker holding the same shell.

Resisting a worker with arbitrary host-user shell access needs a runtime and workspace boundary that
makes policy state unavailable for the worker to mutate. That does not exist yet. Until it does,
this is a correctness mechanism, not a containment one.

Policy state holds portable identities and nothing else — no local path, no credential. It outlives
the run that wrote it and it gets read by eye.

### An observation says a thing happened, and nothing more

**Four facts, and a row that names one has answered a different question.**

| | |
|---|---|
| host | where it ran — `uname -n`, on every row |
| selector | who permitted it — `authority`, and a run without one may not deliver |
| worker | what produced it — `FOUNDRY_WORKER`, and left out when nothing says |
| under | what the host says it runs on — `FOUNDRY_UNDER`, on `run.began`, and **never left out** |

Core names the field and never the value, the same rule that keeps `foundry:defect` out of core.

**No fallback for the worker.** The selector falls back to a git address because a run with nobody
recorded may not deliver. A run with no named worker is ordinary, and a guessed name is worse than
none.

**`under` is the opposite, and on purpose.** A host that stated nothing writes `under=nothing`,
because an absent field and a host that said nothing read alike, and only one of them is a fact.

**Core cannot check it and does not try.** Floor may not name what it runs in — `bin/hosts.sh` is a
gate on exactly that — so the host says, and the record says what it was told. **Two runs are told
apart by it. Neither is checked by it.**

**Naming a worker permits nothing.** It widens no allowlist and satisfies no clause — the same weight
as every other observation.

**`observe` takes no event a pass steers by.** A `pass.`, `claim.`, `run.` or `judge.` line steers
the next pass, so the verb refuses those four prefixes, exit 2. Floor writes others, such as
`gate.finished` and `item.read`, and `observe` takes them as it always did. Writing the file directly is the same user's,
and #419 owns that.

**What is still one thing.** The outward actor. A push and a pull request go out on whatever
credentials are ambient, so an autonomous act still appears as the person who installed Foundry.
#156 owns that, and it needs an identity a person creates.

`observe` records one. Four columns — when, the host that wrote it, the event, and named fields —
and a field nobody set is absent rather than empty.

**It is not evidence.** Completion never reads this file. Recording `gate.finished result=pass` says
a gate finished; satisfying a clause wants a trusted producer, a ref and a clause to bind to, and an
observation carries none of the three.

Three choices, and here is why each went the way it did.

| Question | Answer | Because |
|---|---|---|
| where they live | inside the run | a run has been carried between machines and its history went with it. A run somebody deletes took its history too, and that is honest |
| whose clock | the recording host's, and it names itself | two machines do not agree. Order inside one file is the order it was written; across two there is none |
| what a worker may write | anything, about itself | nothing above reads it as authority, which is the boundary floor already holds |

**The format was picked by one property.** POSIX makes an append atomic only under `PIPE_BUF`, so a
row that fits lands whole and two writers cannot tear each other's. A row that would not fit is
refused rather than written. Twenty writers at once leave twenty whole rows, and the suite counts
them.

**Floor records the moments it already knows** — a run began, an item was read, a gate finished, a
delivery went out. Nothing is kept as a total, so how many gates failed before one passed is counted
from the rows.

`observed` reads every run this home holds, one row each, with the run named first. Two runs over one
work item compose there without either having heard of the other, and neither holds the other's row.

Nothing is summed. The rows go out as they were written and the question is asked with `awk`.

**`observed` reads the whole home in one `awk`.** It forked twice a run — `basename` and the
reader — and over 150 runs that cost **19.7 seconds. It is 230ms**, and the 375 rows are identical.
`FILENAME` names each row's run, so one pass reads and names.

**Asking costs no fork a run.** `how_far` reads the ladder with a glob and a `read` loop, never
`$(ls …)` and `$(awk …)`. Measured on a home of 150 runs: **`runs` went 12.1 seconds to 244ms, and
the answer is byte-identical.** [#561](https://github.com/attac-t/the-foundry/issues/561) named the
fork; an independent judge gave the shape.

**A host is settled when no run holds a workspace.** `settled` answers 0 when nothing is in flight,
and 29 with the runs that are.

**A run whose work left says where it went.** A run's base is pinned and its charter hangs off it,
so merging the trunk in makes the run ungradeable — `basing.md` calls that invariant 1 working. The
work comes out and lands as an ordinary branch. **That is the correct path, and floor had no word
for it.**

```sh
sh bin/run.sh observe landed sha=87cdb8a
```

| | |
|---|---|
| the trunk holds that commit | **`landed at 87cdb8a`** |
| it does not, or this checkout never saw it | **`says it landed at …, and this checkout cannot find that on origin/main`** |

**The record is a check, never a claim.** That line is one anybody may write, so `settled` asks git
whether `origin/main` holds it. The stamp stays beside it either way.

**Seven runs here sat at `graded` with their work merged, and nothing said so.** A finished run was
not mislabelled. It was unmentioned.

A workspace is the part a worker writes to, so replacing a host under one loses work nobody recorded.
A run that only charted holds none, and a delivered one has finished.

Three of the four conditions a safe boundary wants fall out of that single test — an attached session
and a gate mid-run both hold a workspace. **The fourth is a transition floor has no word for**, and
nothing here pretends otherwise.

**Each run in flight carries the time it last moved, and a run that has gone quiet is named.**
A stamp says how far a run got and nothing about whether it is still going, so one abandoned in
the spring and one working now printed the same line.

| | |
|---|---|
| quiet under the bar | the stamp alone |
| untouched at the bar or past it | **`nothing touched for N days or more`** |
| what it reads | `observations`, and the workspace down to the checkout's top. **A `git status` counts**, because that writes `index.lock` |
| `FOUNDRY_QUIET_DAYS` | the bar, in days. Two by default |

**Three words were refused before this one, and each refusal moved the reading.** `stalled` claimed
a state the filesystem cannot establish — a copy carries a fresh time. *Nothing written* dropped its
subject. *Observations not written* named the file and **still called a worker at a keyboard idle**,
because coding writes the workspace and never that file.

**So both are read.** By floor's own count, 107 of 183 runs hold nothing but `run.began` — so one
file alone was wrong about most of them. Whether untouched means stranded is the reader's call.

**A run that ended cleanly now says so.** The `SessionEnd` hook writes `session.ended stage=<how
far>` into whichever run the checkout points at. **A line proves a clean end and a missing one
proves nothing**, because a killed session never reaches the hook — so this narrows the reader's
call and does not settle it.

**The answer comes from `find -mmin`.** Turning an ISO stamp into an age needs `date -d` on GNU and
`date -j -f` on BSD, so the question goes to the filesystem instead.

**Minutes, and not whole days.** `-mtime` counts days and the hosts round the remainder
differently: GNU and POSIX discard it, and a reader reports that FreeBSD and macOS round up — so a
two-day bar would fire there after one. **`-mmin` has no remainder to round.** Measured at the
boundary: `+2879` takes 49 hours and leaves 47.

**Neither `-mmin` nor `-maxdepth` is POSIX**, and this call needs both. Whole days were chosen to
keep the call portable, and the argument was contradicted on its own line. **The bar is GNU and
BSD, and this page says so rather than claiming anywhere.**

**Two `find` calls for the whole list, one substitution a row, and a second on a quiet one.** Measured on the live home:
431ms for the first, and a substitution is 18ms.

**The second call goes six levels, because that is where a commit lands.** A run holds
`units/01/workspace/<slot>`, so the checkout is five deep and its `.git` is six. Measured on this
home: **1.2 seconds warm, 13.2 cold**. Pruning `.git` measured 33.8, on a walk that carried no depth
at all — so that number is an unbounded walk's, not a prune's.

**What it misses is narrower than it looks.** Creating, renaming or deleting a file moves its
parent, and `src/` is depth six — so a write-by-rename one level in is seen, which is how vim,
emacs and `sed -i` all save. **Missed is an in-place rewrite, and anything two levels down.**

**`settled` already spends thirty seconds**, nearly all of it in `runs` over 144 of them. This adds
three per cent, and the deep walk would have added forty. [#561](https://github.com/attac-t/the-foundry/issues/561) owns that thirty.

**`FOUNDRY_QUIET_DAYS` is the caller's, not the repository's.** `.foundry/gates` and
`.foundry/judged` are files a repository commits. This is an environment variable whoever types the
command sets, so it is a preference — **checked before use, and a value that is not a count of days
is named out loud and ignored.**

**A leading zero is refused, and so is a fifth digit.** `00` is minus one, `08` is not a number in
base 8, `010` is seven, and twenty digits overflow. **A bad bar is worse than a silent one:** `find
-mtime +-1` does not fail — measured, it matches a file made seconds ago, so every run would read
quiet at once.

**The filesystem is not the record.** A run restored from a copy carries a fresh time and reads as
working. The stamp beside the word is the durable fact.

**A row names the runtime that wrote it.** `run.began` and `gate.finished` carry `runtime=floor/x.y.z`,
read from the manifest beside the script rather than compiled in.

A run's bar is pinned at a base commit and cannot move. The implementation applying it can, and until
now no row said which one did. Nothing compares them yet — RFC-001 revision 20 says what would decide
whether anything should.

**A moment floor records cannot refuse.** An observation is not evidence, so a home that will not take
one must not stop the work somebody asked for. `observe` still refuses when a person asked for it.

### An aside is kept, and blocks nothing

**And every run's is read, never only this one's.** An aside is written for whoever comes next, so a
reader shown one run's has been shown the least useful half. Each row names the run it came from.

**Measured before that changed: one aside, across every run ever made here.** A verb that records
where nobody reads is a verb nobody reaches for — and the one that existed named a real defect in the
suite that nobody had acted on.

A run learns things its own bar does not cover. `aside` records one, and `deliver` prints them after
it says where the work went.

**It is not a clause, not evidence and not a grant.** Completion never reads one, so a run holding
ten still delivers, and a run holding none is not missing anything.

The alternative was worse both ways. A run that widened itself to act on what it noticed would be
doing work nobody selected. A run that dropped it loses what it learned, which is how the same
discovery gets made three times.

### Two deliveries, and whether they join

`reconcile` asks the source what else is open against this target, and tries the merge in a tree
beside the run. It names the deliveries it clashes with and the files they both change, and answers
26. Clean, or nothing else open, answers 0.

**Nothing coordinates them.** No scheduler, no lock, and no run reads another run's workspace — a
branch name is all that crosses, and the source is what knows it.

**It never reads as clean when it could not say.** A branch nobody could fetch and a merge nobody
could try are both counted with the clashes. The question was whether these join, and a run that
cannot answer has not answered yes.

Reported, never refused. A clash is a fact about two deliveries and a fault in neither, so delivery
stays exactly where it was.

### Merging is a third grant

`grade` reads and runs. `deliver` proposes. **Neither is landing work in the trunk**, so `merge` is a
grant of its own and absent by default.

`merge` refuses unless the run is authorised, complete, and the delivery's head is the commit its
evidence names. That last one is the contract: a head that moved after grading is a tree nothing
answered for. It also refuses a source that will not take the delivery.

**It grades as `deliver` does, so it hears the item first**, and a yes deleted since `deliver` holds
it. It asks for its source before that, so a source missing is 3 before any hearing. It hears as
whoever is signed in, and *Who may answer, and what a yes is* says what that costs.

**Then the checks the target branch requires, asked rather than assumed.** The branch's own rules
name them; every other check in the rollup belongs to the repository and bars nothing. Each one that
did not pass is named, and one that never started is named apart from one that came back red.

**So the bar is the source's bar.** A branch requiring nothing is a branch checking nothing, and
floor inherits that instead of holding a line nobody drew. Weaker than refusing on the whole rollup,
and honest.

A retry after a merge that already landed says so and merges nothing twice.

**Provider permission is not authority, and neither implies the other.** Anything that can run `gh`
can merge whatever this file says. The grant records intent and withholds nothing; the identity
Foundry runs under is what refuses. `.foundry/practice` opens by saying so, and a human adds the
line — a run proposing its own authority is not a grant.

---

### A delivery names its item, and does not close it

`Closes #7` is GitHub's keyword. On merge it shuts the issue, whatever its `## Done when` list says.
Floor writes `Refs #7` instead, so a delivery says which item it answers and stops there.

**It shipped closing every time.** Three issues were closed by merges over nineteen unticked boxes,
one of them the issue about closure integrity. Nothing was wrong with the merges — the tool asserted
something no run can know.

`policy closes` is what changes the word. It is the one grant that names no repository, because a run
reads one item and there is nothing to point at.

| | |
|---|---|
| nothing granted | `Refs #7` — the item is named, and stays open |
| `policy closes` | `Closes #7` — GitHub shuts it on merge |

The grant is keyed by the item, so it cannot outlive the item it was given for.

**Floor still reads no part of the item.** It never sees the list, never counts a box, and cannot
tell a met one from an unmet one. A person reads it and types one line — the same shape as
`targets add`, and for the same reason.

---
### One reading of a run

**`run.sh status` prints the run, what ran, what met its bar, and what is still missing.** Each part
comes from the reader that already owns it, so it keeps nothing and grants nothing. #736's box 19.

| Part | Printed by |
|---|---|
| the run | its name, its item, its delivery and its worker |
| ran | the ledger, as `evidence` prints it: each gate that ran, each handoff and each verdict |
| decided | for a run that was shaped: who sat, who a missing label left out, and each clause nothing derived, with who proposed it and what a hand said |
| met | each clause the grader passes at the workspace's head, and whom it accepted |
| missing | what `complete` would name, at that same head |

**What a hand said is one of four**: `yes by <hand> at <when>`, `struck by <hand> at <when>`,
`asked, no answer yet`, or `never asked`. A struck clause is never printed under *met*, and a derived
clause is never under *decided*, so the two never share a part.

**It never says the run may deliver.** `deliver` refuses on five things before its grade, and
`status` asks none of them:

- the grant, 18
- an item another host holds, 30
- commits the run did not make, 32
- a history it cannot trust, 33
- a rule file it changed, 58

Asking the grant opens a worktree, and asking the claim renews it.

**One head, read once, while a workspace holds one.** *met* and *missing* take the same commit, and a
commit landing while `status` reads reaches neither. With no workspace head, *met* grades nothing and
*missing* looks for the workspace again, so an `open` landing between the two shows a head *met* never
saw. A ledger row landing between the two reads can still put a clause in both parts, or in neither. A handoff is written before its judge runs, so *ran* can show a
judge that has not answered yet.

**A run `complete` cannot read, `status` cannot either,** and it exits with the same code. Otherwise
it exits 0, whatever is missing.

**It hears the item once the run and what ran are printed**, when the charter holds a clause nothing
derived. So a source nobody can ask stops it at 20, and a clash of hands at 49, 50 or 51. The run and
what ran are shown by then. It writes nothing it heard: it keeps no record of its own.

---
### A delivery names its record

**The body is the brief or the commit's message, then what floor recorded, then what each judge
found.** The record is the run, the commit the push sent, and the charter by the digest every
handoff stamps. Then it says what met each clause there.
**`deliver` reads the head once.** The ancestry check, the grade, the push and the record all take
that one commit. A commit landing meanwhile, even from a `pre-push` hook, reaches none of them.
`deliver` refuses an unmet clause before it pushes, so every clause the record lists was met.
Each is named by whom the grader accepted: every judge its panel names, or the kind of row it
trusts. A gate that was not run is named in those words, with the commit it last passed at. The brief above
it is its author's words, and may say anything. The adapter adds its marker last. Decided on #736.

**With no brief, the delivered commit's message stands where the brief would**, fenced, and `deliver`
says so. When more than one commit sits above the base, one line says how many. Only the last one's
message is carried. A brief still comes first, and then no message is carried. The run keeps the
message as `message`, beside `brief`. #1077.

**The GitHub adapter hands `gh` the body on standard input, never as one argument.** A command line
has a cap, 32,767 characters on Windows, and a body GitHub would take can be longer than that.

**A clause nothing derived also names each yes it stood on**: who said yes, when, and the line. It
reads the hearing the grade read, never a row, and `status` says the same under *met*.

**Beside each judge it names the worker `run.began` recorded.** A run that recorded none says so,
and says nothing checked that its judge did not write the work. It reads the record, never the
worker the shell names. `status` says the same under *met*, and under *run* whether or not a panel
clause is met yet. #1076.

**The check a verdict meets reads its own shell instead.** A pass runs `new` and `judged` in one, so
there the two agree. A person can run them in two, and then the check may have held a worker the
line never names.

**A shaped run's record adds one line**: who sat, and who a missing label left out. A clause a hand
struck reads `struck by <hand> at <when>` and the line, since nothing met it and nothing had to. A
clause the panel proposed names its proposers.

**Below the record, what each judge found.** Each clause a panel met names each judge, with the
worker beside it. Its report follows, fenced at the left margin, as the judge wrote it, less its
verdict line. #1075.

**A report is carried only when its checksum matches the `report` its receipt stamped.** Each of
these reads as one line saying which it is:

- a report that no longer matches
- a report whose judge was last asked about a commit other than the one delivered, naming both
- a report with nothing above its verdict line
- a receipt with no report beside it
- a judge with no receipt in the run

**The GitHub adapter still drops a line that is only this item's own `Closes` or `Refs`**, fenced or
not. A carried commit footer of that shape is dropped inside its fence.

**A message or report that names this host is withheld whole.** One line says why. It names the file
by the run's id and a path inside the run. Withholding it whole keeps it as its writer wrote it, and
cutting a line out would not.

Floor compares these, without case:

- this host's home as `HOME` holds it
- for a home on a drive, `/c/…`, `C:/…`, `C:\…` and `C:\\…`, and so WSL's `/mnt/c/…`, which holds `/c/…`
- each address the delivered commit, and every commit above the base, carries as author or committer

A home of `/` names nothing. **A name floor cannot form is carried**:

- a forge account, or a person's name alone
- `~`, or a path split across two lines
- a path in any spelling not listed above

**A message or report that holds a credential in a shape below is withheld whole too**, by the same
line. `lib/credentials.awk` reads each shape as a prefix and the run of characters after it:

- a GitHub token: `ghp_`, `gho_`, `ghu_`, `ghs_` or `ghr_`, then 36 letters and digits or more
- a GitHub token: `github_pat_`, then 22 letters, digits and `_` or more
- a private key: a `-----BEGIN … PRIVATE KEY-----` header, with or without a word before `PRIVATE`
- an AWS access key: `AKIA` or `ASIA`, then 16 capitals and digits or more
- a model vendor's API key: `sk-ant-` or `sk-proj-`, then 20 letters, digits, `_` and `-` or more
- a signed link: `X-Amz-Signature=` or `X-Goog-Signature=`, in either case, then 64 hex digits or
  more
- a signed link: `sig=`, then 46 letters, digits, `%`, `+`, `/`, `=`, `_` and `-` or more

**Any other credential is carried.** A PGP key block is one. So are an AWS secret without its key
ID, and any other `sk-` key. A prefix with too short a run is carried, and so is prose naming one.
A text holding two shapes is named by the earlier one above. The home and the addresses are read
before any of them.

**A reader that cannot run withholds the text**, since a read that failed must never read as a
credential that is not there. Its line says *it holds what floor could not read for a credential*.

**So does any read that did not finish.** Each read's capture ends with a line `.` that only its own
success writes. So a fork that failed, or an awk that errored, is never read as clean. The line
names the read that did not finish:

- *what floor could not read for this host's home directory*, or *for an address its commits carry*
- *what floor could not read for this host's names*, when a list of them could not be read
- *what floor could not read for this text*, when the read of the text as a whole did not finish

A failed home read is named before a credential the third read would find.

**A push would publish a message before the body is composed, so `deliver` reads first.** It reads
the message of every commit above the base, through the one it carries, with the same reader. A
shape stops it, 57, and nothing is pushed. The line names the commit and the shape. A reader that
cannot run, or commits that cannot be listed, stop it the same way.

**57 has two fixes.** A person rewords the message in a new commit, made through `commit` and graded
at its own sha. A host repairs a reader that cannot run. The pass that began the run stops at 57,
and any pass after it waits on a person.

**`commit` reads the message it is handed first, the same way.** A message holding a shape is
refused at 57 before the commit is made, and `produced` gains no line. A reader that cannot run
refuses the same way. A pass whose worker meets 57 there stops at its command, 45. #1156.

**A credential can still reach `deliver`, four ways.** A person accepts a commit. A read fails at
`deliver` alone. A hook rewrites a message after `commit` read it. Or a worker's own PATH defeats
the read, since its command runs in its own shell. `deliver`'s read stays for all four.

| Exit | Means | Remedy |
|---|---|---|
| 57 | a message holds a credential, or none could be read: at `commit` nothing is committed, at `deliver` nothing is pushed | reword it in a new commit, graded at its own sha; or repair the reader |

A commit below a base the remote lacks is pushed unread. Only a run a person opens on an unpushed
ref has one, since a pass starts from origin's tip.

**Only what a model wrote is read.** The brief, the title and the lines of the record are carried
unread. Clause text a panel proposed is among them, and so is a hand's yes. `body brief` carries no
judge's report.

**No line of a carried text renders outside its fence.** The fence is one backtick longer than the
longest run the text holds, and never shorter than three. It sits at the left margin, where no list
item can hold it.

**No word floor did not write is live in the record.** The worker, a clause's text, a judge, a
member, a proposer, a label and a hand's words each sit in a code span of their own. Its fence is
one backtick longer than the longest run inside, with a space inside each fence. Every line ending
becomes a space. GitHub's renderer links no mention in a span, and #1187 showed a closing word
there closes nothing. Whether a mention there still notifies is unmeasured.

**Carried text has two bounds, in bytes: 16,000 for any one message or report, and 48,000 for all of
them with their fences.** A text over a bound is cut at its last whole line under it. One line names
its file by the run's id and a path inside the run.

**Floor cuts the texts to keep a body under about 65,000 bytes.** GitHub refuses one over 65,536
characters, and no text holds more characters than bytes. The rest is room for the source's footer. The texts share what the
brief, the record and floor's own lines leave under the cap. They never share more than 48,000.

**Floor never cuts the brief, the record or its own lines.** Its own lines include:

- the heading over the judges, and each judge's heading
- the line saying how many commits sit above the base
- each line that stands in for a text it withheld or did not carry
- each line saying where a text was cut

When those pass the cap, the texts get nothing. Past GitHub's own limit, GitHub refuses the body after
the push. A cut line can run four bytes past what the measure allowed, so the cap is about 65,000.

**A second `deliver` on the same branch pushes the new head, and the request keeps its first
body.** One run, one delivery: the request is not rewritten, and the run keeps the body it sent.
So the request then names the older commit, and `deliver` says so, naming both.

**The body is a setting.** `body brief` in `.foundry/practice` sends the brief alone. With no brief it
sends the commit's message. When two or more commits sit above the base, the line saying how many
follows it. `body record`, or no line, sends the record too, and what each judge found. It is read at
the run's base, so no worker sets it. A word that is neither is named, and
the record is kept.

---
### A kind is the source's word, not Foundry's

`source read` also asks the source what the work **is**. A directory carries `kind: defect` in
frontmatter. GitHub carries a label called `foundry:defect`. Core is told `defect` by both and knows
neither spelling — `source kind` prints it, and exits 1 when the source said nothing.

**A repository's own labels are its own.** A tree Foundry does not own already has `bug`,
`enhancement`, `blocked`. Reading those would make a stranger's vocabulary into Foundry's authority,
so the namespace is the whole of the rule: `foundry:*` is Foundry's, everything else is the
repository's, and nothing crosses without a human.

The literal `foundry:` exists in one file, and floor's own suite fails when it appears in another.
A prefix anywhere else is portability already leaked.

**A kind is not authority and not a bar.** Nothing reads it yet. It widens no allowlist, moves no
clause and selects no target, so a run without one is ordinary rather than blocked.

**An item is one kind.** Two answers is a choice between two things a human wrote, and floor refuses
at **31** rather than making it. A source with nothing to say is fine; a source with two is not.

#### The inventory

| Kind | The work is |
|---|---|
| `defect` | something that is wrong, and the item says what right looks like |

**One, because nothing reads a kind yet.** A taxonomy invented ahead of its reader is a vocabulary
nobody obeys, and the refusal above only holds while the list is short enough to be obvious.

**Adding one is a decision, not a convenience.** Every kind is a word a stranger's repository must
learn, and a second one is the moment `source kind` starts meaning something.

Six were proposed and none survived, each for its own reason:

| Proposed | Why not |
|---|---|
| `goal`, `maintenance`, `experiment` | no reader. Three words for a distinction nothing acts on |
| `proposal` | a pull request already is one, and GitHub says so without a label |
| `human` | `source ask` posts the question. A label repeats what the comment already says |
| `go` | **authority is a stamped record**, and a label alone carries no actor, no time and no revision |

`go` is the one worth stating plainly. A label that means *approved* is authority wearing a signal,
and whoever clicks it is whoever has write access. `authority` names the person, the moment and the
run, and a label alone names none of them. A pass reads who put its label on, and when, from the
source's record. *Who the run answers to* says what it stamps.

#### Foundry does not write labels

A person does, in one line per kind, and the description is what makes it removable:

```bash
gh label create foundry:defect \
  --description "Foundry reads this as the kind of work. Delete it if you do not use Foundry."
```

The source contract carries words and writes none of its own — a verb that created labels would be
floor deciding a repository's vocabulary for it.

**That description is the whole of the removal story.** Someone who has never heard of Foundry finds
the label, reads what it is for, and deletes it. Nothing else has to know it existed.

---

## The charter

What must be true for this run to be good. One file, in the run.

```
clause    <id>  Gate|Judged|Decided  <text>
pin       <id>  <target>  <ref>  <source>  <sha>
gate      <id>  <command...>
judge     <id>  <who>  <command...>
rounds    <id>  <who>  <n>
proposer  <id>  <who>
```

A command is the last field, so spaces and quotes need no parser. One `judge` line per member — a
clause naming one mind is not a panel.

**`rounds` is a record and not a field on `judge`, and the command being last is why.** A limit after
the command could not be told from it, and one before it moves a field three readers strip by
position. A member with no `rounds` record is asked for ever.

**A judge's command may be absent and a gate's may not.** A gate with no command grades nothing, so
one is refused. A judge with no command is a clause only a person can answer, which is every judged
clause floor had before a runner could ask one.

| Kind | Truth | Checked by |
|---|---|---|
| `Gate:` | deterministic | code |
| `Judged:` | meaning or quality | an independent judge |
| `Decided:` | new meaning | a human |

A clause's id is its meaning — not its kind. Fold the kind in and `Gate: tests` and `Decided: tests`
become different clauses, so weakening one goes unnoticed.

One clause may have many pins. A clause whose meaning comes from two repositories names both, each at
its own base ref. Pins are separate records because inline ones make dropping a target and deleting a
clause the same edit, and monotonicity has to tell those apart.

A clause with no pin is **introduced**. It stays introduced. Re-deriving keeps it, and its panel with
it, and never gives it provenance it did not earn. *A clause nothing derived*, below, says how one
binds.

### A Gate names a gate

`Gate: tests`, never `Gate: ./check`.

`lib/detect-gates.sh` resolves the name. It is the only file here that may know an ecosystem exists,
and nothing above it learns why. A repository declares its own gates in `.foundry/gates`; detection
guesses when it does not.

The charter pins what the detector read and records what it resolved to. `charter check` runs the
detector again:

| Finding | Means |
|---|---|
| `moved` | a pinned file's sha changed |
| `resolves elsewhere` | the same gate name now yields a different command |
| `reads elsewhere` | the same gate is now said to read other files |
| `deleted` | something derives that the charter no longer holds |
| `unpinned` | a gate the detector yields, with no pin on this repository |
| `unresolved` | a gate whose resolution record is gone |
| `forged` | a clause whose text is not the text its id was made from |
| `ambiguous` | one id naming two meanings |
| `repeated` | one id holding two commands |
| `unprovenanced` | a gate record with no pin at all |
| `unclaused` | a gate record with no clause |
| `notagate` | a gate resting on a clause that is not a `Gate` |
| `uncheckable` | a pin on another repository — **printed, but the command still exits 0** |

The last four read the charter alone. `unpinned` names a gate the **detector** yields;
`unprovenanced` names a **record** in the file. Both are about a missing pin, and they are different
questions — one asks what should be there, the other what is.

`uncheckable` is the one finding that does not fail. Every multi-target charter has one, and failing
on it would make `check` useless for the shape it exists to support.

Both drift findings exist because they catch different hands. Editing `.foundry/gates` moves a sha.
Adding a file the detector prefers moves the answer while every pinned sha still matches.

### A gate is graded as the base wrote it

The pin covers `.foundry/gates`, the file the detector read. It does not cover `check.sh`, the file
the command runs — so a run could rewrite the script grading it, record a pass, and deliver, while
`check` answered 0 the whole time. Nothing a pin covers had moved.

`gates` now takes each of those files from the base before it runs anything. **Only the gate's own
file.** Everything else the run changed is still what is graded, and a run improving a gate is graded
by the gate it agreed to.

The base blob is planted in a tree holding the work, not the base tree checked out. That is why no
gate changes: a script anchoring to its own root still lands on the work.

**A command reaches more than it names.** So the substitution follows what a script *runs* — `sh x`,
`bash x`, `. x`, `source x`, `awk -f x` — and what those run, to a fixed point. `bin/gates.sh` names
no gate script; every one of them is reached this way.

What a script only *mentions* is left alone. A gate naming a file in a message would otherwise have
the run's own work graded as the base wrote it, which is the opposite failure — work nobody could
ever pass.

**A path built from a variable is not followed, and that is where this stops.** Here the boundary
falls between the gate harness and the suites it invokes by expansion — so **a run can weaken its own
plugin's tests and be graded by the weakened copy.** That is real, and it is not hypothetical: the run
that added `substitutions` rewrote two of floor's test files and was graded by its own.

**Measured on sixty commits. Thirty-three touch a plugin suite, and twenty-eight of those change the
code that suite grades.** Following the closure through the variable would put more than half of all
work behind a second, human-landed step — the rule a gate-set change already obeys, applied to every
run that writes a test.

So it is a trade with a cost on both sides, not an oversight. #341 holds it, and landing either side
is a person's act.

**A change to the bar itself cannot be graded by a run, and floor now says so.** Adding or removing a
gate rewrites the file `agree` reads to know the set — so `agree` compares one tree's list against
another's and fails, while passing by hand at the delivered tree.

That is this rule working. Every path out of it is closed by the bar's own guards: dropping the clause
is a removal monotonicity refuses, and editing the declaration moves a pin.

**So landing a bar change is a human act, like merging.** When a gate fails, floor names every file it
took from the base, because that is the likeliest cause and it used to be invisible.

### A kind decides what may answer it

`Gate`, `Judged` and `Decided` say how a clause's truth is established. Until now the trust level was
**recorded and never read** — so a gate exiting 0 satisfied a `Judged:` clause, whose whole point is
that no command can answer it.

| Kind | Answered by | Written by | Once a hand says yes to it, nothing derived |
|---|---|---|---|
| `Gate` | `machine`, or `carried` where the gate was not run | `gates`, and `evidence record` for a name no pin holds | never: a `Gate` is not introduced |
| `Judged` | `judged` | `judged`, or `evidence verdict` and `evidence receipt` by hand | the bench, less its proposer |
| `Decided` | `human` | an answer where the item is | `yes <question> <commit>`, recorded at that commit |

**A green gate does not satisfy a `Judged` clause**, whatever name it is recorded under. That is
what the kinds are for.

**A verdict comes from something that did not produce the work.** That is the whole of what `judged`
means, so floor refuses one naming the run's own worker.

**It cannot prove who typed it.** The file is writable by the same user, and §2.5 says so. Refusing
the one name floor already knows is what an honest record can do — no more.

**A second producer has now written one.** *A second harness wrote one*, below, records what it
attested and what it left out. One judge is still one judge, by the same rule that keeps every seam
in §2.6 marked.

**And a `Judged` clause is derived from a declaration, never guessed.** `.foundry/judged` declares
one — `judge  text` — and this file is the source, so every clause here pins to it.

**A `reach  judge  command...` line beside it says how the runner asks that judge.** A
`rounds  judge  n` line says how often it may be asked. A `bench  judge...` line names who judges a
`Judged` clause nothing derived. Each word is a member, a comma parts them too, and more lines add
members, each once. A `shape` line names a member who proposes clauses before any work, as *A panel
shapes the charter* says. `reach`, `rounds`, `bench` and `shape` are reserved first words, so no judge
may be called any of them. Five record kinds in one file need a word to tell them apart. Only the
first field can carry it, and the clause text is already the line's tail.

**A judge already called `bench` or `shape` becomes that kind of line.** A run that derived its clause
then refuses its next `derive` at 6.

### A clause nothing derived

`charter introduce <kind> <text>` adds one. **It stays introduced, and it binds only once a hand's yes
stands**, as *Who may answer, and what a yes is* says. Then its kind's own answer meets it.

| `introduce` | Answers |
|---|---|
| a `Gate` the base names | 2: `charter derive` pins it |
| a `Gate` the base does not name | 55: nothing could meet it |
| a `Judged` clause, and no `bench` line at the base | 55 |
| a `Judged` clause whose bench is only its proposer | 55 |
| a `Judged` clause | the bench as its panel, and who proposed it |

**55 is one fact with one fix**: nothing at the base could meet the clause. The fix is a line at the
base, and only a new run reads the base. The kind, one line and a kind change are refused first. A
run with no base refuses at 6, as `derive` does.

**A `Judged` clause goes to the bench at the base, less the member who proposed it.** `introduce`
reads the bench, and each member's `reach` and `rounds`, in a checkout of the base. It refuses a
reach or a limit as `derive` does, 6. It writes one `judge` record a member, and a `rounds` record
where one is named. `proposer <id> <who>` names the worker `FOUNDRY_WORKER` names, or each member
`charter shape` hands the same writer, one record each. With no worker named there is no `proposer`,
and the panel is the whole bench. All of it lands in the clause's own write.

**The proposer is whoever introduced the words first.** A second `introduce` adds only a member the
panel lacks, each once, and a proposer only where none is recorded. **It never seats a member recorded
as proposing the clause**, whoever wrote that record: a panel's `charter shape` may record several. A
member it records as proposer leaves its seat in that same write, since an `introduce` naming no
worker seats the whole bench. A clause derivation pinned takes no panel from it.

**Re-deriving carries the panel.** Each introduced clause keeps its `judge`, `rounds` and `proposer`
records through a derivation, since a pass derives again on every resume. A clause derivation pins
leaves its panel behind: the declaration names its own.

**`check` holds an introduced panel to the bench at the base**, less every member recorded as
proposing it. A member with no `judge` record is `unresolved`, and introducing the clause again mends
it. A base `check` cannot read is a finding too, never a bench of nobody.

### A panel shapes the charter

**Before any work, the members the repository names propose clauses, and a named hand takes or
strikes each one.** `charter shape` asks them. It stands on the bench, the hands and the hearing.

**A `shape` line in `.foundry/judged` names one member and how it is reached:**

```
shape  <member>  @adapter <name> <digest>  [<label>]
```

Five or six words, counting `shape`. The member is `<model>:<role>`, as a judge is written. The digest
is the adapter's `shape.sh`, as `git hash-object --no-filters` takes it. **The entry point is pinned
apart from the judge**, so an edit to the judge's `run.sh` never moves what shapes, nor the reverse.

| | |
|---|---|
| where it is read | at the run's base, in one checkout of it, beside the practice's hands. A worker's commit seats nobody |
| a line of any other shape | 6, naming each: under five words or over six, a third word not `@adapter`, a name that is no adapter, a pin that is no digest |
| a member named twice | sits once, on its first line. The second is never read |
| a sixth word | a label. The member sits only when a hand the practice names put that label on the item last |
| a source that cannot list labels | 27, and 20 for one nobody could ask, as the offer answers |
| a base that cannot be read | 6, as `derive` refuses one. *No member* is said only of a base that was read |

**Who sits is decided once a run**, at the first shaping, and written to `shaped/seats` in one rename.
A later wake reads the file and never the labels, so a label put on after the first shaping seats
nobody. A person who needs a member added mid-run starts a new run.

**`charter shape` asks each seated member with no contribution once, then answers by the first row
that fits:**

| Found | Exit |
|---|---|
| a contribution refused | 56, naming the member, the line and the file |
| a seated member with no contribution | 21, naming each |
| each seated member recorded | 0, once what may enter has, and each proposal has its row |
| no `shape` line at a base it read | 0, and nothing is written or said |

It refuses first as `derive` and `authorise` do. No charter or no item is 1. The wrong repository or
no base is 6. No resolver is 3, and a declaration nobody can read is 22.

**A pass runs `charter shape` between `charter derive` and `open`**, so shaping needs no command of its
own. *What a pass may take* says how a pass routes each code.

**Each entry point is checked before any member is asked**, so one drifted pin never spends another
member's call. An entry point the plugin does not ship is 21. One that is not what the pin says is 40.

**Each attempt is handed a brief**, `shaped/<member>-<n>.brief`, written before the call. It names the
run, the member, the attempt and the base. Then come the seven words below, in floor's words, and
`shaped/bar` whole. The bar is the charter and the item fenced as data, as a judge is handed them. It
is **written once**, at the first shaping. So a member asked on a later wake reads what the first one
read, and no brief holds another member's words.

**A member runs where it can read nothing but its brief.** Floor makes `${TMPDIR:-/tmp}/floor-shape-<pid>`
fresh, runs the entry point there with stdin closed and `FOUNDRY_RUN` unset, and removes it after.
Exported, as this page tells a person to, the run reached the host's hooks in the member's session.
Kernel's read the run's memory in, and floor's can write into the run. **Every other variable still passes
through**, and the judge's call keeps `FOUNDRY_RUN` too: #1102 owns both. What it prints lands
whole in `shaped/<member>-<n>.returned`, and the last line it writes on stderr rides the attempt's row.
**A shaping killed mid-call leaves its room behind**, and no later shaping removes it, since each
names its own pid.

The anthropic entry point asks with no built-in tool, and no MCP server from a config file:

```
claude -p --model opus --output-format json --tools "" --strict-mcp-config --no-session-persistence
```

| Flag | Gives | Does not give |
|---|---|---|
| `--tools ""` | no built-in tool: no file write, no edit, no shell | MCP tools, which stay loaded |
| `--strict-mcp-config`, naming no config | no MCP server from any config file | account connectors, which have a switch of their own |
| `--no-session-persistence` | no transcript kept on disk | anything about what loads |

**Measured once, on 29 September 2026**, on Claude Code 2.1.284, signed in with a login whose
sessions carry account connectors. The call's `system/init` event listed no tool and no MCP server.
**Which flag dropped the connectors is not measured.** Eight start hooks ran before the model
answered. The harness also made an empty `memory` folder under `~/.claude/projects`, named for the
room's path, and that path changes with each call.

**What still loads.** Without `--bare`, `claude -p` loads what an interactive session would, from the
working directory and from `~/.claude`. The directory is empty, and `~/.claude` is the host's: its
CLAUDE.md, auto memory, plugins, skills and hooks all load. **So the claim is narrower than *writes
nothing*.** The model has no built-in tool and no MCP server from a config file. Whether a connector
can hand it a tool that writes, on another host or version, is unverified. The host's hooks and
plugins are the host's own code.

**Why not `--bare`.** It skips all of that, and it reads an API key and never a login. On a host that
signs in with a login every call would then be missing. The vendor says `--bare` will become the
default for `-p`, and such a host would then fail every call, the judge's too.

**The entry point owes floor a code of its own**, never a judge adapter's, whose 1 also covers prose:

| Code | Means |
|---|---|
| 0 | a model answered this call, whatever it said |
| 1 | no model answered: no harness, a harness that failed, or an answer with no words |
| 2 | floor handed it nothing: no brief, or one it cannot read |

The anthropic one asks for one JSON object. It says 0 only when that object holds `"is_error":false`
and a result with a line of words, and it prints the result as bytes. It says 1 for text where JSON
should be, `"is_error":true`, an empty result, a harness exit that is not 0, and no `claude` on the
path. **Its stub table, `adapters/anthropic/tests/shape.sh`, runs last in `tests/judge.sh`**, so the
adapter's one audit runs both and fails when either does. No codex entry point ships: codex refuses to
run outside a repository, and a member runs outside every one.

**Floor decides each attempt from the code, then from the lines:**

| The entry point says | What came back | The row says | Then |
|---|---|---|---|
| 1 | anything | `missing: no model answered` | asked again at the next shaping |
| 0 | no line with words | `missing: no lines` | the same |
| 0 | `nothing`, maybe beside unknowns and objections | `recorded` | it proposes nothing |
| 0 | each line in shape | `recorded` | its proposals are weighed |
| 0 | any line out of shape | `refused: line <k>: <the line>` | 56 |
| 2, any other code, or killed | anything | `missing:` and the code or the signal | asked again |

**A contribution is lines, and each opens with one of seven words.** `lib/contribution.awk` is their
one reader, and `charter shape`, the question and `status` each read through it.

| Line | Says |
|---|---|
| `propose <kind> <text>` | a clause this run should be judged against. `<kind>` is `Judged`, `Decided` or `Gate`, exactly |
| `why <text>` | why the proposal above it matters |
| `evidence <text>` | what shows it |
| `objection <text>` | the strongest case against the proposal above it |
| `unknown <text>` | what the member could not settle |
| `recommend <text>` | what a hand should do with the proposal above it |
| `nothing` | the member has nothing to propose |

A field line names the proposal nearest above it. So a `why`, `evidence` or `recommend` line above
every proposal is out of shape, and an `objection` or `unknown` there names none. `nothing` may stand
beside those, and never beside a `propose` line. A line is read as a yes is, less its backticks.
Spaces and a carriage return go at either end, and the first word is read in any case. **Backticks
stay.** A yes loses one pair, since a person may copy it from a rendered question. A member prints its
lines, and each must open with one of the seven words. So a line wrapped in backticks is out of shape.
A blank line is no line. A proposal's text holds no tab or carriage return, as `introduce` takes a clause. One space
parts it from its kind, since a text opening with a space would read two ways. **Any other line
refuses the whole contribution, and nothing is repaired.** The word is `propose` and not *claim*,
since *claim* already means taking an item.

**Only what a pass can meet enters**, once each seated member is recorded and none refused. Each
distinct proposal, by kind and words:

| The proposal | Enters | Its row's reason |
|---|---|---|
| `Judged`, each panel member reached by a `reach` line at the base | yes | `introduced, proposed by <members>` |
| `Gate` | no | `a Gate is never introduced: charter derive pins the gates the base declares` |
| `Decided` | no | `a Decided clause needs a person to complete it, and no pass does that: #1061` |
| `Judged`, and the base names no bench | no | `the base names no bench` |
| `Judged`, and the bench names only its proposers | no | `only its proposers sit on the bench` |
| `Judged`, and a panel member has no `reach` line | no | `no pass can ask <member>: the base gives it no reach` |
| words the charter holds already, or an id another clause holds | no | `the charter already holds a clause under its id` |

**The panel is the bench at the base, less each proposer**: every seated member whose contribution
proposes those words, in any kind. The clause enters through `introduce`'s own writer, handed its
proposers, so `derive` and `introduce` stay the charter's only writers. When nothing enters, the run
goes on with its derived charter and nothing is asked. The rows keep what reached nobody, and #1064
owns carrying it to a person.

**The ledger keeps two rows.** `shape.attempt` holds the member, the code, the attempt and what floor
made of it, written once the call ends: **the one write that decides**. `shape.proposal` holds one
proposal's words, `0` when it entered and `1` when not, who proposed it, and why. It is written once
each, after the charter's writes. A resume reads the rows, never a file being there. It numbers an
attempt from the briefs, so a kill loses a call and never a contribution.

**A run is shaped once each seated member has a contribution, none is refused, and each proposal has
its row.** On a shaped run `charter shape` asks nobody and writes nothing. A clause the charter holds
counts as its proposal, entered, when its kind, words and `proposer` records all match. So a kill
between the charter's write and the rows strands nothing.

**`authorise` asks nothing while a shaping is unfinished.** A refused contribution is 56. A member with
no contribution is 21, and so is a proposal with no row, and each message says which. A run never
shaped goes on as it did.

**A pass killed mid-shaping leaves the shaping running**, #1046. The call in flight still answers, and
the shaping records it: a row the next wake reads. It then asks each member left on the list it read
before its loop, so it can ask one the next wake has recorded since, and write that row too. If each
member is then recorded, it enters what the panel may and writes the proposal rows, beside whatever the
next wake is doing.

**What this cannot hold.** A member and a proposer are names a record reports, and floor proves
neither, #156. A failure the entry point does not know, inside a result at `"is_error":false`, reads
as prose and is refused; the file keeps the words. A person may skip `charter shape` or run it after
`open`, and `authorise` refuses only a shaping that began and did not finish. A judge that answered
before a late strike had the struck clause in its brief, and its answer stands at that commit. One
shipped entry point and floor's fixtures prove the seam, and no second vendor does, #1084. A worker can
write `shaped/` as the same user, #419.

### A repository owns the choice of judge, not the code that reaches one

Reaching a standard judge used to cost a repository 227 lines it kept, copied and never fixed.

Three forms of reach, told apart by the first word:

| Written | Runs |
|---|---|
| `@adapter <id> <digest>` | an adapter this plugin ships, at exactly that content |
| `@custom  <command...>` | the repository's own command, and the line says so on purpose |
| `<command...>` | the repository's own command. Every declaration written before `@` existed |

**A first word beginning with `@` is a transport and never a command.** A mistyped one is named
here. Handed to a shell it would answer *command not found* about a fault in the declaration.

The two custom forms are one behaviour and two records. A bare command works and always will.
`@custom` says the choice was deliberate — so a reader six months on can tell a script somebody
meant from a copy nobody migrated.

**The path is built, never searched.** One directory under the plugin root this runner ships in, one
file, and no second candidate anywhere:

```
<plugin>/adapters/<id>/run.sh
```

A shaping member's entry point is `<plugin>/adapters/<id>/shape.sh`, built the same way and pinned
apart, as *A panel shapes the charter* says.

**No `$PATH`.** An install elsewhere would answer for this one. **No newest-installed.** That is a
package manager written in shell, on the one path where being wrong is worst. **No file in the
repository.** That is the copy this exists to end.

**The pin is a digest and nothing else.** A tag, a version and a range all read as a yes while the
thing they name moves underneath. `git hash-object --no-filters` takes one, and floor reads the same
way — the bytes, never what a repository's line-ending rules make of them.

**A shape nothing could honour is refused at `charter derive`, before a person is asked.** A pin that
is not a digest, a name that is a path, a transport nobody wrote. None works on any machine. None
reaches the file somebody authorises.

| | When | Exit |
|---|---|---|
| the pin is not a digest, or the id is not a name | derive | 6 |
| the first word is a transport nothing reads | derive | 6 |
| the adapter is not one this plugin ships | judged | 21 |
| the adapter is here and is not what the pin says | judged | 40 |

**An adapter this host lacks still derives.** That is a fact about a machine, not about the
declaration. A repository may authorise an adapter before it installs one, exactly as it may declare
a gate whose command is not here yet.

**Upgrading is a line somebody edited.** Foundry ships the fix. The repository commits the new
digest, in a commit its own history keeps. `sh bin/adopt.sh upgrade` writes that line and says both
digests, and it commits nothing.

**A run may not edit that line.** The declaration is pinned to the base, like every other source a
bar comes from. So the charter and the tree disagree, and `judged` refuses at 7 before it asks
anyone.

**One bad release does not break every repository at once**, and that is the objection this answers.
Each repository judges at the digest it committed. A bad adapter shipped tomorrow is a digest nobody
has said yes to, so nothing changes for anyone. It reaches only a repository that upgrades to it —
which is a commit, reviewed like any other.

**What it costs is the other half of that.** Install a new plugin and every repository pinned to the
old adapter refuses at 40 until it commits the new digest. That is the design working, and it is
still work — the refusal prints both digests, so the fix is one line.

#### What the pin proves, and what it does not

| | |
|---|---|
| proves | the file about to judge is the file the repository named |
| proves | a run that rewrote the adapter is refused. Nothing else here sees that |
| does not | that the plugin is what Foundry shipped |
| does not | anything about the harness the adapter calls. #332, still open |
| does not | that a receipt's own two keys were checked |

**The binding refusal happens before the adapter runs**, and that is the one that counts. An adapter
handed the receipt can rewrite the whole file, matching keys included — and it can rewrite them to
the charter's own pin, because it can read the charter. Floor read the digest first.

**A repository is answerable for its own pin, and that is a check somebody can run.** Nothing in
floor compares the digest a repository commits to the adapter its tree holds. Here, `bin/judged.sh`
does — one gate, `git hash-object --no-filters`, red on a drifted pin. A repository installing floor
inherits none of that and would write its own.

Whoever can rewrite the adapter can rewrite the core that digests it. The digest is git's, so it is
SHA-1 — a strong accident detector, a weak defence against a prepared collision.

**A repository on a non-default git object format pins what that format produces.** Floor compares
what it computes against what was committed. A mismatch refuses, which is the safe way round.

**A cold read reuses that and adds nothing.** Somebody who did not write a file says whether they
understood it. That is a judgement, so one line carries it:

    a-reader  doctrine.md was understood by somebody who did not write it

No verdict blocks `complete` and `deliver` at 15. A verdict about an older commit refuses at 35. A
handoff nobody recorded refuses at 36. The producer as its own reader refuses at 2.

**The pin names the declaration, never the artefact.** `doctrine.md` is clause text and nothing
more, so no verdict here is bound to that file's blob. **Staleness is whole-commit**: any change
stales the read, and a change to `doctrine.md` is not told apart from a change beside it.

A second declaration file was written and deleted. It pinned the clause to the artefact, and a pin
names the source a bar came from, never its subject — so invariant 1 forbade the run from editing the
very file the read exists to protect. **This is generic `Judged` behaviour pointed at a readable
file. It is not artefact-bound cold-read enforcement, and #417 owns the binding it lacks.**

**Selective, never every file.** A repository names the few whose meaning has to survive a cold
read. A bar over the whole tree is a bar nobody meets.

**A check here proves presence, completeness, binding and an outcome. It never proves the words are
clear.** No script judges prose, and none claims to.

### A receipt is what a runner writes down

`evidence verdict` takes five things typed at a prompt. `evidence receipt` reads a file, and the
file is the whole contract: **any harness able to write these lines answers the same clause.** Floor
writes none and names none.

**Everything from here through *What the receipt cannot do* is what a producer is handed.** So no
run's own answers belong inside it — a judge given them has been given its reply. The block ends
where *Monotonicity* begins, and a generator cutting it stops on that heading.

One key per line, the value is the rest of the line, `#` comments and blanks ignored.

**The vocabulary is closed.** A key floor has no reading for is refused. In a record it looks
exactly like a key that was checked.

```
run        2026-09-04-a-receipt-01
clause     a stranger can read it
candidate  4e1f9c07b1d0a2f3e5c8b9a7d6e4f2c1a0b3d5e7
role       a-reviewer
adapter    some-harness
brief      2f8a1c
verdict    approve
report     9d3e7b
round      1
time       2026-09-04T11:02:00Z
```

| Required | Vouched for, or absent |
|---|---|
| `run` `clause` `candidate` `role` `adapter` | `context` `fresh` `prior` |
| `brief` `verdict` `report` `round` `time` | `adapter_pin` `adapter_digest` `commands` |
| | `requested_model` `self_reported_model` |
| | `requested_provider` `self_reported_provider` |
| | `requested_effort` `self_reported_effort` |

**`adapter_pin` and `adapter_digest` are the runner's, and they come in pairs.** The first is the
content the repository authorised; the second is what the file on disk actually was. A repository's
own command has neither, because nothing pins one and an invented key reads exactly like a checked
one. **A gap between them is a refusal**, whether a run caused the receipt or a person wrote it.

**And the pin answers to the charter, not only to its own receipt.** A pair agreeing with each other
and with nothing else would be consistency wearing the look of authority — so `adapter_pin` must be
the digest the charter's reach gives, and a receipt claiming one for a judge reached by a command of
the repository's own is refused. That is what makes the key mean what this page says it means.

**There is no `model` key, and that is measured rather than careful.** An adapter was driven here in
its json mode. Its stream carries a thread handle, the reply and the usage. It names no model, no
provider and no effort. Asked outright which model it was, it gave a different name from the one
requested.

So the doubt sits in the key. `requested_` proves intent and no more — an alias or a fallback
changes what ran. `self_reported_` is what the thing said about itself. **A bare `model` reads as
fact to every reader and every script, and the caveat beside it gets skipped.**

**What a receipt proves outright is narrower and real:** one thread returned review text, and
whether that thread was new.

**A missing field is the honest answer.** Nothing is defaulted and nothing is written `unknown`.

**`commands` is a key because it is counted.** The harness writes a stream and the adapter counts the
command lines in it, so the number is a reading of a record rather than something a judge said about
itself — which is the whole difference between this key and `model`. Optional for `context`'s reason:
a reach with no stream has nothing to count, and a zero invented there would read like one somebody
took.

One round on 14 September ran **169** commands through one judge and **0** through the other, and no
receipt said either number. The asymmetry showed when the machine fell over.

**`context` and `fresh` are optional, and that is a decision.** A fresh thread hands back a new
handle and a resumed one hands back the same. So a producer with threads can attest both. One with
none would be made to write `context unknown`, which reads exactly like a handle somebody checked —
the failure the missing `model` key exists to prevent. So the shape is gated and the truth is not.
`fresh` needs a context to be about, and it says `yes` or `no`. **Floor cannot verify a handle it
did not issue.**

### The runner asks, and writes half the receipt

`run.sh judged` runs the command the charter pins for each judge, and records what came back. **The
command comes from the charter and never from the caller** — `judged` takes no argument at all, which
is the same shape `gates` has and for the same reason.

Four steps, and floor does three of them:

| | |
|---|---|
| floor writes the brief | the run, the clause, the candidate, the base, the round, the charter, and the item the run bound, fenced as data — into `judged/<id>.brief` |
| floor records the handoff | with that file's digest, so the bar going over is written down first |
| floor writes the binding half of the receipt | into `judged/<id>.receipt`, before anything is asked |
| the judge appends what it saw | `adapter`, `verdict`, `report`, `time`, and whatever else it can vouch for |

**The item travels as evidence of what was asked, and its words grant nothing.** The charter is
what the work is judged against, and a difference between the two is a finding. Decided on #736.

**The fence is a mitigation, not a control.** Each fence line carries the digest recorded when the
run read the item, so no text inside can end the fence for a reader that compares the whole digest.
Floor counts the lines shaped like an edge itself. A copy edited since the read, one never digested,
or a run that bound no item says so, and nothing is read fresh. **A worker is not stopped:** it
writes this record as the same user, so it can rewrite the digest too, or read a changed source
again. #419 owns what binds, and a case pins the limit until it does.

The command is handed two variables and nothing else:

```
FOUNDRY_BRIEF     the file to read. Floor digested this one, and the receipt answers that digest
FOUNDRY_RECEIPT   the file to append to. Floor has already written the fields it knows
```

**A key floor wrote is a key the judge may not restate.** `run`, `clause`, `candidate`, `role`,
`brief`, `round`, `prior`, `adapter_pin` and `adapter_digest` are the runner's. The grammar already
calls a key said twice two answers, so an adapter writing its own `candidate` is refused rather than
believed. **That refusal is the whole mechanism**, and there is no second one.

**The binding keys are core's for a reason of their own.** They say the vendor code had authority,
so vendor code writing them would be vouching for itself.

**The receipt is read by the verb a person types.** Same keys, same refusals: a runner cannot reach a
satisfaction a hand-written receipt could not.

| | Exit |
|---|---|
| the charter names no judge | 8 |
| a judge nobody said how to reach, a run that rewrote the file its judge runs, or a transport nothing reads | 7 |
| the command is not on this host, or a signal killed it. An adapter this plugin does not ship | 21 |
| the adapter that would judge is not the one the repository authorised | 40 |
| a judge answered and did not approve, could not answer at all, or had already given every round the charter allows | 39 |

**The base is named beside the candidate**, because a judge asked what changed needs both ends. A
run whose base is its own head has no range between them, and what such a judge reads is the tree.

**The receipt decides, not the command's exit code.** A judge that exits non-zero has its words put
on stderr and its receipt read anyway, because a harness that failed and said `unavailable` in the
file has told floor more than its exit code did. Only 126, 127 and a signal are read as *nothing
ran*, which is what `evidence record` already does.

**The handoff is written before the judge is asked**, so a judge that never ran still leaves a row
saying the bar went over. That is the point of `handed`: whoever handed it over said so first. What
is absent is the verdict, and absence is what refuses.

**Nothing bounds how long a judge may take.** `gates` bounds none either. A judge that hangs hangs
the run, and the remedy is the caller's.

**One judge with no reach stops the verb, and that is deliberate.** A charter mixing a reachable
judge with one only a person can answer cannot be run through `judged` at all. Skipping the second
would leave its clause unmet and look exactly like a judge that refused, so the runner names the
cause instead.

**Rounds are counted, and a charter may bound them.** The round is every verdict that judge already
gave on that clause, plus one. Round two is a second invocation at a second candidate, because a
refused judgement is answered by new work.

**A member who answered at this commit is not asked again.** Every answer holds its ref: an approval,
a refusal and an unavailable alike. Asking again spends a round, and it can only cancel a yes. So
`judged` skips a member whose latest handoff at this ref carried this charter's bar, and that
answered it. It still counts what that member holds, so a refusal keeps it at 39. A member handed an
older charter is asked again, since its answer met a bar the run no longer holds. So is one whose
latest handoff went unanswered: a re-ask that died. A new commit asks everyone.

**`rounds  judge  n` in `.foundry/judged` is the ceiling.** It derives into a record of its own,
`rounds <id> <who> <n>`, one per clause that judge sits on. At the limit the runner records a
deadlock and does not ask: no brief is written, no handoff, and nothing runs.

| | |
|---|---|
| no `rounds` line | asked for ever, which is what every charter written before this held |
| a limit that is not counted from one | refused at `derive` — 6, and `0` is refused with the rest |
| a limit edited into the run's own charter | drift. `check` says `bounded elsewhere` and `judged` refuses at 7 before it asks anybody |

**The ceiling is the charter's, exactly as a gate's command is.** `judged` takes no argument, so no
caller sets one. It runs `check` before it asks, so no worker raises its own by editing the charter
it is graded against. Raising it is a commit to `.foundry/judged`.

**A deadlock is recorded as one, and the reader that tells it apart was already there.** The row
carries code 3 — what a receipt saying `deadlock` maps to. So `complete` says *never judged it*, not
*no approval from* and not *refused here*. **Three facts, three remedies**, and this one is answered
by whoever owns the budget.

**It is recorded at the commit the run stands on.** A run that commits again and does not re-ask
reads as silent until it does. Every other verdict in this ledger behaves that way, and the remedy
is the same: run the verb.

**A judge the run rewrote is refused, and a judge the run added is not.** `gates` plants the base's
copy and grades against it. A judge writes a receipt rather than exiting a code, so a substituted one
leaves nobody able to say which copy answered. The refusal reads what the base holds, so a script
this run introduced has nothing to compare against. #341 owns the rest of that seam.

### What a receipt is refused for

| | Exit |
|---|---|
| there is none, or it holds nothing | 37 |
| a key with no reading, said twice, or claiming nothing | 37 |
| **every field an answer carries is absent** — the runner's context, and nothing appended | **21** |
| a required field absent | 37 |
| `fresh` naming no context, or answering neither `yes` nor `no` | 37 |
| a round that is not a count, or a later round naming no prior | 37 |
| a bare `model`, `provider` or `effort` | 37 |
| the handoff recorded no brief, so there is nothing to compare | 37 |
| it authorises an adapter and names none that ran, names one nothing authorised, or the two differ | 40 |
| its pin is not the one the charter's reach gives | 40 |
| it answers for another run, or for a brief that changed | 38 |
| the candidate is not where the work is | 35 |
| nothing handed that judge the bar | 36 |
| the role is this run's own worker, is nobody the charter asked, or the clause is not `Judged` | 2 |

**21 is the round that did not happen.** The runner writes the context before the judge is asked, so
a killed round leaves a file that exists and proves nothing. The required-field reader would name
`adapter` and send a reader after an install. **Nothing answered is a different fact from an answer
missing a line**, and it takes the code a judge that never ran already has.

**`verdict` may also say `deadlock` or `unavailable`.** Neither is a judgement. They record an
exhausted review budget, or a harness nobody could reach. Both stop the delivery, and **completion
keeps them apart from a refusal.** A refusal is answered by new work. Neither of these is.


### What the receipt cannot do

**Every field is written by whatever wrote the receipt.** A fuller record is still a record, and
none of it is a credential — #156 owns making the actor real.

**The brief check proves consistency, never authorship.** Floor compares two digests it was handed,
one at the handoff and one on the receipt, and reads no brief. One adapter writes both, so matching
digests say the bar did not move under the judge. They do not say the digest is of the brief it
claims.

**A substitution nobody records is invisible, and half of that is now closed.** `adapter` is still a
label floor reads nothing into. What is no longer a label is which code had authority: a shipped
adapter is reached at a content the repository committed, and `adapter_pin` beside `adapter_digest`
says both. **What that does not cover is the harness the adapter then calls.** Ask harness A, get
nothing, let harness B answer — floor sees one adapter running, exactly as pinned, and cannot see
past it. #332 leaves that half open, and `how` is prose for a person.

**A repository's own command has none of this.** `@custom` and a bare command are unpinned by
design, because a repository that wrote the script already owns it. The pin answers a different
question: whether the code Foundry shipped is the code Foundry shipped.

**Every refusal the suite checks is driven by fixtures the suite writes.** A fixture is written by
whatever is being tested. So these prove the reading holds, never that a producer elsewhere would
write one floor could read.

---
### Monotonicity

The set of requirements may grow. It may never shrink.

**The kinds are not a scale.** `Judged: the interface is understandable` raised to `Gate:` asks for a
command that cannot exist, and `Decided:` carries authority no command can hold. They say how truth
is established, not how much of it there is.

So a human may not change a kind at all. Deciding a requirement is established differently is new
meaning, and new meaning belongs in a committed artifact where derivation finds it. Only `derive`
sets a kind, and only by establishing provenance — which is also what happens when something
introduced later becomes derivable. Provenance arriving is not promotion.

A clause is its text, so a changed requirement is a different clause. Every weakening is therefore a
removal, and the refusal to drop is the whole invariant.

**The baseline is what the pinned artifacts derive now** — never a previous run's charter. A human who
relaxes a rule commits it, and the next base carries it. A buggy derivation would otherwise become
law. So `Decided:` clauses do not carry forward: a decision meant to last belongs in a committed file.

### What `check` reads

Most findings compare the charter against something outside it — the detector for a gate, the pinned
sha for a source, the id for the text. Two do not.

`ambiguous` reads the charter alone. So does `unsound`, which judges every `clause`, `pin` and `gate`
record **as a record**: a gate whose id appears twice, or carries no pin, or no clause, or a clause
that is not a `Gate`. Nothing outside the file answers those, so nothing outside it was asked — and
for four rounds each of those tampers reached the gate stage instead, one refusal at a time.

`awk -v id=123` compared against a field is a strnum, so `$2 == id` matches `0123`: a gate is pinned
to one reader and unheard of by the next. Five such comparisons are still in the runner. What changed
is that the disagreement now refuses — `unsound` keys on subscripts, which are text, so it reports
`unprovenanced` and `unclaused` for the id nobody wrote.

### What `check` still cannot see

**A deleted introduced clause.** An introduced clause has no outside: nothing derived it, nothing
pinned it, and the charter is the only record it existed. Delete the line and `check` reports
nothing.

**A clause, a pin and a gate written together.** `unsound` catches a record missing its half; a whole
triple that agrees with itself contradicts nothing, and every other reader looks outside the file for
an answer this one carries inside it. Writing all three is the same act as editing the charter and
its pins together, which the boundary below already names.

Closing that needs a ledger the charter cannot edit, which is the evidence stage. Until then a
`Decided:` clause is exactly as durable as the file holding it.

### What this is not

The charter is a file the worker can write, as the same user. `check` catches accident and
unattended drift. It does not resist a worker editing the charter and its pins together.

Containment is the workspace boundary's, and `open` holds it.

### Only this repository, for now

`charter derive` reads the repository it is run in, and refuses to run anywhere else. A target is
declared and never cloned, so there is nothing on disk to read for any other target until the
workspace seam lands. Deriving clauses for a repository nobody checked out would be introduction
wearing provenance.

### A second harness wrote one

**This sits outside the block above on purpose.** That block is what a producer is handed, and this
one holds a producer's answers. Put it back among them and the next judge is given its reply.

**Every receipt before this was written by a person or by the suite.** `codex-cli 0.150.1` wrote
one, and floor took it.

It was handed the clause its repository pins, the reviewer it answers as, and the run that asked. The
path to the code, and this format verbatim from here. **Nothing else about the work, and no model
named anywhere.** It read the code, ran the tests, wrote its report and hashed it. Then it wrote the
receipt, in the one directory it could write to. **Nobody edited it.** Its last act was to print the
file back. The stream's copy of that is byte for byte what floor read.

The clause went unmet to met. Then the four breaks refused against that same file. A missing `time`
and a bare `model` at 37, a changed brief at 38, a moved candidate at 35.

```
run        2026-09-05-r2-0000
clause     every refusal names the field that was missing
candidate  24b640d6b904a953426b324d8da8e850138e9332
role       a-reviewer
adapter    codex-exec
brief      bec729d7f932df65812ce15ceb6ea5e62b6eebb4
verdict    approve
report     837782a2962482ac32db95453cd9a69be11420a4
round      1
time       2026-09-04T23:21:57Z
requested_model  gpt-5.6-sol
requested_effort max
```

**The receipt says `codex-exec`, and floor reads nothing into that.** `codex-cli 0.150.1` is the
version the caller ran, not a fact the record checked.

**That adapter is called `codex` now, and this record is not edited to match.** Nobody edited it is
the sentence above, and a quoted record rewritten to agree with today makes that false. A name
floor reads nothing into is a name that may move.

**What it left out is the finding.** It could see the reply it had produced, and not the thread that
carried it. So it wrote no `context` and no `fresh`. Nobody asked it what model it was, so it wrote
no `self_reported_model`. Five of the seven optional keys are absent, and the record says nobody
checked them.

**`requested_model` and `requested_effort` came out of this run's own ledger.** The brief named
neither. The handoff had recorded the command that invoked the judge, and the judge read it back.
That is what `requested_` means, and the only place the answer existed.

**One producer is not two.** One harness, one call, one outcome. The four breaks were driven through
that file by hand, once. Every refusal the suite checks is still a fixture's.

---

## Who the run answers to

A run exists because a human selected the work item. It is stamped once, in `authority`, with when,
who, and the run:

```
2026-08-16T21:14:03Z	ada@example.com	2026-08-16-ship-the-flow-0000
```

**A run made by hand answers to whoever ran `new`, from the second it ran.** `FOUNDRY_WHO` names
them; `git config user.email` is the fallback every checkout already has.

**A pass's run answers to the hand that put the label on, from the second it went on.** Both come
from the one line the offer gave the item, as the source recorded them. So the stamp says when the
work was asked for, and `pass.began` says when the pass took it. A pass that reads no second or no
hand there stops before any run, 2, and the next wake takes the item again. So a pass's run never
answers to git's address.

**Three fields, where evidence has seven, and it is a different file.** This names no clause, so it
can satisfy none — and a record with no `ref` cannot satisfy the completion invariant, which reads
its ledger existentially. Keeping them apart by store is what makes that true; a field to sort by
would not.

**Nobody is an answer, and is written as one.** `new` changes nothing in any repository, so it is the
wrong place to demand a name. Delivery is the right one, and `complete` reads the stamp.

---

## Gates

```bash
sh bin/run.sh gates
```

Runs the gates the charter pins, in order, and stops at the first that did not pass, answering 14.
Each that ran is recorded and named on stderr with what it answered. **Each gate behind the red one is
named too, with the one that stopped it**, and has no row, so the run still may not deliver. A red gate
bars its commit for good, so the gates behind it could only spend the machine. A gate this host cannot
run ends the call at 21 instead, and names only itself.

**A repository that wants every red gate in one go pins one command that runs them all.**

**The command comes from the charter, never from the caller.** `evidence record tests true` writes a
`machine` record for a gate named `tests` that ran `true` — a pass nobody earned. `gates` takes no
command at all, so the only thing it can record is what the pinned command did.

It refuses on drift before running anything. A moved pin is a command nobody authorised, and
evidence for it would sit in the ledger looking exactly like evidence for the one they did.

One ref for the whole set, taken before the first gate. A gate that commits cannot move the tree the
gates after it are recorded against.

Each gate runs with its target's checkout as the working directory — §2.4. One checkout exists
today; a gate named `tests` in a two-repo workspace is otherwise ambiguous.

A recorded command gets `/dev/null` on stdin. The gate list is the loop's own stdin, and a gate that
read it swallowed the gates behind it — but the rule outlives that: evidence of something that waited
on a human is evidence nobody can reproduce. This holds for `evidence record` too. It is the stream,
not the terminal: a gate that opens `/dev/tty` still finds one.

A gate runs where its pin says it came from. One checkout exists, so a gate pinned to another
repository has nowhere to run, and one of them refuses the set. Whether the charter's records hold
together at all is `check`'s question, not this one — see **What `check` reads**.

### What a gate reads

A repository may say what a gate reads. **Then floor does not run that gate again while those files
are the same.** One line in `.foundry/gates`, and a second line for the same gate adds to it:

```
tests  sh tools/check.sh
reads  tests  src/ tools/data/ package.json
```

**It is a promise: nothing else can change this gate's answer.** Floor cannot test it. Leave a file
out, and a change to it can land unseen. A pass lasts one day, so the next real run finds it.

A gate stands on an earlier pass only when all of this is the same:

- the repository, the host and the command
- every file named, and every `.gitattributes`
- each script floor can see the command run

The pass must be under a day old, from a gate that ran. One red over the same files, however old,
and the gate runs.

**It runs too where floor cannot be sure.** A file edited and not committed, a stray file under a
named folder, a script no commit holds, a ledger nobody can read, or a gate script this run changed.

**A link means the gate runs every time**, whether it is named, sits in a named folder or is a
script. Git holds the name it points at, and never the file behind it.

**Floor cannot see a row typed into a ledger by hand**, nor an edit git was told to ignore. Either
could earn a pass the gate never gave. Whoever can do that holds the same account floor runs under.

**Every surface says the gate was not run**, and names the commit and the run it stands on. Its row
is `carried`, never `machine`. It answers a `Gate` clause and nothing else, and no row stands on it.

| Say | Because |
|---|---|
| `package.json` for `npm test` | floor follows `sh x`, `bash x`, `. x`, `source x` and `awk -f x`, and no other tool |
| `bin/lib.sh`, where a script says `. "$here/lib.sh"` | floor follows a path written out from the root. One built from a variable, or after a `cd`, it does not |
| the script in `sh x.sh; other` or `if sh x.sh; then` | a `;` or a `)` touching the path hides it, in a script as in the command. In the command, a quote does too |
| nothing, for a gate that reads an ignored folder | git holds no such file, and `vendor/` is one |
| nothing, for one that reads the network, the environment or git history | no path names them |
| nothing, for one whose output a later gate reads | not run, it writes nothing |

**A run cannot say it for its own gates.** The base's line is the one that counts. `charter derive`
refuses a line naming no declared gate, no path, or a path the base does not hold. A path is a name,
never a pattern.

**Every floor that grades the repository must be 0.112.0 or later.** An older one takes `reads` for a
gate, cannot run it, and stops. #1217.

---

## The workspace

```bash
sh bin/run.sh open
```

One isolated checkout per selected target, under the unit that owns it. Prints where. Opening twice
attaches to what is there and clones nothing again.

**A clone, never a worktree.** A worktree shares `.git` with the checkout it came from, so a worker
could move the source's refs — the isolation this exists for, absent.

**Built beside the slot, renamed into it.** The slot does not exist until the checkout is whole, so
nothing ever reads a half-made one as finished. A creator that dies leaves `<slot>.building`, which
is recoverable and is never mistaken for a workspace. The `mkdir` on that path is what serialises two
sessions — `mv` onto an existing directory moves the source *inside* it and exits 0, so a rename can
never be the thing that refuses.

**A slot's name is decoration; its digest is its identity.** Folding punctuation to `-` put
`acme/a-b`, `a/b`, `a.b` and `a_b` in one directory.

**Twelve characters do not make a collision impossible, and nothing claims they do.** They buy
rarity. What makes a collision *safe* is that attaching compares the origin and finds another
repository's checkout — two targets on one slot is refused, never shared. The guarantee holds at any
prefix length; the length only decides how often a reader meets that refusal.

**The base ref is a label, checked against the run's frozen selection.** It lives in a repository the
worker owns, so a worker can write it — what it is compared against is not. That makes it the same
kind of guard as the charter: it catches a workspace built for another ref, and it does not resist
someone editing both sides. Containment is the runtime boundary's, and there isn't one.

Everything `open` refuses answers **16** — the target was authorised and the home is writable, so 5
and 3 would each name a remedy that changes nothing.

| It says | Means |
|---|---|
| `is not a checkout of` | something else is at that path — yours to remove, not floor's |
| `is being checked out` | another session holds the build path, or one died holding it |
| `has no ref` | the target has no such branch, tag or sha |
| `could not clone` | the objects could not be read from this checkout |
| `appeared while it was being built` | another session published first |

**It may not exist for a run nobody authorised.** `open` runs `authorise` rather than restating any
of its twelve reasons; a workspace is where mutation happens.

Local objects, remote identity: cloning from the checkout needs no network, and the origin is then
the identity the target names — so a branch pushed from here goes where the target says rather than
where this machine happened to be.

**One adapter is not a proven seam.** §3 holds a seam unproven until two adapters satisfy it, and
this is one — a clone, on this machine, of a target this checkout already is. It says nothing about
containers, VMs or sandboxes. A target this checkout is not is named and refused rather than guessed
at: a URL rebuilt from an identity carries no credential.

---

## Provenance

```bash
sh bin/run.sh commit "Add the gift card table"
```

**`commit` is the only verb that commits.** It is also the only one that records. A cherry-pick, a
merge, a rebase or a bare `git commit` leaves no record, so `deliver` treats it as a stranger.

Three files, beside the workspace. All three are append-only.

| File | Holds | Written by |
|---|---|---|
| `base` | the sha each target started from | `open`, once per target, never again |
| `produced` | every sha this run made | `commit`, after the commit exists |
| `accepted` | a person's account of one sha | `reconcile accept` |

`deliver` walks from the base to the head and puts every commit it finds to those files.

| Exit | Means | Remedy |
|---|---|---|
| 32 | a commit is carried that no record accounts for | account for it, or drop it |
| 33 | the ancestry cannot be trusted | open a new run, from where the work is |
| 34 | the worker tried to account for its own ancestry | a person does it |

**33 is the fail-closed path, and it covers three faults.** No base was recorded. The base or the
head cannot be read. The base is not behind the head. All three end the same way: what this run
recorded no longer describes what it is delivering, and a new run is the only honest answer.

**A run that opened before its base was recorded cannot deliver.** Adopting its head now would name
every commit already sitting there as one this run made. That is the exact fault this exists to
catch, so floor refuses instead of guessing.

### Provenance is not consent

A commit this run made needs no human. Asking a person to sign off every normal commit would end
unwatched work, and that is not what this is for.

A commit nobody can account for is different. `reconcile accept <sha> <reason>` writes one line: the
sha, who is named, the date, and why. One sha per call, appended, never edited.

**The worker may not write one.** It produced the work, so a record it writes about its own commits
is the producer signing off its own bar. `reconcile accept` refuses while `FOUNDRY_WORKER` is set,
and names the person from `FOUNDRY_WHO`.

**That is a record, not a credential.** Both variables are whatever the environment says. A person
with a shell can set either. [#156](https://github.com/attac-t/the-foundry/issues/156) owns making
the actor real, and nothing here claims it already is.

### A run never carries the rules a pass obeys

**A run's own work may invalidate authority and never create it.** A pass reads its rules from
three files: `.foundry/practice`, `.foundry/gates` and `.foundry/judged`. So `deliver` refuses a run
whose diff changes any of them. It reads two trees, the base against the head, so a file added,
deleted or renamed away counts. It refuses before it reads the grade, and nothing is pushed.

| Exit | Means | Remedy |
|---|---|---|
| 58 | the run changed a file a pass obeys, or the change could not be read | a person lands that change in a request of their own |

The pass that began the run stops at 58, and any pass after it waits on a person. A request opened
by hand is not read here: a worker holds the same credentials, and #156 owns making the actor real.

### What provenance does not see

Provenance comes from the record alone. Never an author, a message, another ref or a patch id —
those are things you notice, not proof.

It says nothing about whether the commits are any good. That is the charter's job.

---

## When a run ends

**Nothing here makes you look back, and that is the gap.** A run records what happened. Whether
anything was learned from it is a person's act, or a skill's.

`kernel:retrospect` asks the four questions and needs no Floor. Where Floor is installed, its
answers belong in the run's own record — `run.sh observe` takes one, and it outlives the session.

A learning that dies with the harness was never a learning.

---

## May this run deliver?

```bash
sh bin/run.sh complete
```

Exit 0 means yes. Exit 15 names what is missing.

§2.5 states three conjuncts:

> A run may deliver only when the charter holds at least one clause, at least one target is selected,
> and every charter clause has satisfying evidence stamped at the delivered ref of every selected
> target it governs.

A fourth is invariant 4's, which §2.5's shape supports without asserting: **a human selected this
run.** Its absence is recorded, so completion can read it.

**The bar is met at a sha, not in general.** Gates could pass at commit N, three commits land, and
delivery proceed on evidence that no longer applied. That is the whole of what this adds.

**The first two close fail-opens, not edge cases.** Quantified over clauses and over targets, the
rule is satisfied by an empty charter and by an empty selection — for free. Every fresh run has an
empty selection, and any repository the detector reads no gate from produces an empty charter.

**And `every selected target` means every one.** One checkout can answer for one of them, so a second
selected target is reported `ungradable` rather than passed over. §8's two-target experiment is meant
to fail today; this is the sentence that fails it.

| Finding | Means |
|---|---|
| `unauthorised` | nobody is recorded as having selected this run |
| `nobar` | the charter holds no clause |
| `nothing selected` | no target, so every clause is satisfied over nothing |
| `unmet` | a clause with no passing record at the delivered ref |
| `ungradable` | a selected target with no checkout here, so nothing can be evidenced at its ref |
| `introduced` | a clause nothing derived with no yes standing now, or a `Gate` resting on no pin |
| `unverifiable` | a clause pinned to a repository this checkout is not |
| `nothing delivered` | this checkout has no commit to be graded at |

The last three are not failures and not passes. **They take different remedies, which is why they are
different words.** An `introduced` clause was established by nobody, so the answer is a hand's yes.
The finding names the verb that asks for one. An `unverifiable` clause belongs to a checkout
that does — the workspace seam is what turns it into an answer.

**A clause nothing derived is graded once a hand's yes stands.** Then it reads as its kind does. A
`Judged` one names each member that has not approved. A `Decided` one needs both halves: a `human`
row at the commit graded, and a yes naming that commit.

| A `Decided` clause | `unmet` says |
|---|---|
| its completion never asked | `run.sh source ask completion` asks |
| no yes naming this commit | the line that completes it here, `yes <question> <commit>` |
| a yes naming it, and no row | `run.sh source receive completion` writes one |

**A yes deleted is withdrawn at the next read.** `complete`, `status`, `deliver` and `merge` each hear
the item before they grade, so the four cannot disagree. A clause a yes let bind reads `introduced`
or `unmet` again.

**It keeps no record of its own.** `new` stamped the selection, the charter holds the clauses, unit 01
holds the selection, the ledger holds what ran. A second copy of any of them is a second thing to
drift.

### It never answers whether the work mattered

**`complete` asks whether this run may deliver. It does not ask whether anything came of it**, and
nothing floor records ever will — not the ledger, not `delivery`, not `merge`.

Seven states collapse into one whenever nobody separates them:

> `implemented` · `delivered` · `released` · `exposed` · `reachable` · `used` · `valuable`

**Floor proves the first two and is silent on the rest.** Exit 0 and a merged pull request are not
success; they are a change that met a bar and reached a branch.

The other half of the rule — that what happened afterwards may never set completion — belongs to
#157, and nothing here can enforce it while nothing produces an outcome. RFC-001 revision 23 names
both halves and builds neither.

---

## Authorisation

```
run.sh authorise
```

RFC-001 gives this stage four conditions and two refusals. **Everything that can refuse without a
human present ships here** — both refusals, and the three conditions that resolve to a refusal or a
block. What is missing is the *ask*, which needs a work source to ask through and arrives with it.

| Refused | Because | Exit |
|---|---|---|
| the selection moved since it was authorised | that is a different run | 10 |
| a selected target policy never authorised | condition 4, read side | 5 |
| this run has no charter | there is nothing to authorise yet | 1 |
| the detector yields a gate the charter holds no clause for | condition 3 — re-derive | 12 |
| the charter holds no clause | nothing is described | 8 |
| a shaping member's contribution holds a line out of shape | it was refused whole, and the run is let go | 56 |
| a shaping member has no contribution | `charter shape` asks it again, and nothing is asked of a hand before | 21 |
| every member answered, and a proposal has no row | `charter shape` writes it, and the message names the proposal | 21 |
| a clause is introduced, and `.foundry/practice` at the base names no hand | nobody may answer. Add `authorise <hand>`; only a new run reads it | 49 |
| every hand named is skipped, one or more being floor's account now | floor could never hear a yes. Run floor on an account of its own | 50 |
| every hand named wrote floor's questions on this item | floor cannot tell their yes from its own. Name another hand | 51 |
| the source knows neither `receive <item>` nor `speaker <item>` | it cannot say who wrote an answer | 27 |
| the source could not say whom floor skips, or what was answered | answers read unchecked are no answers | 20 |
| the source holds the clause's question in other words | delete the old question, or start a new run | 17 |
| a clause is introduced, and no named hand has said yes | condition 1 — the question is asked, and a person owns the answer | 11 |
| a clause grades no selected target | a bar that grades nothing is no bar | 9 |

**In that order, and the order carries meaning.** Each refusal names a remedy, and a remedy that
leads to another refusal is worse than one remedy — so the cause always outranks the symptom. An
emptied selection is a *moved* one, not a bar grading nothing. An introduced clause is stopped for
its provenance before its coverage, because *declare that gate* would turn a clause nobody authorised
into a real bar and only then mention it had none. **`introduce` refuses a `Gate`**, so an introduced
one now arrives only by a hand in the charter file. The order guards that one way left.

**A code per remedy, never one code for the stage.** One code would say *refused* and leave the
caller reading prose to find out what to do about it. **The refused run ends.** Re-running planning
against the same pins and the same selection derives the same charter and refuses again, so the
remedy is a gate declared, an artifact amended, or a target selected — never another attempt.

The second refusal has exactly two shapes today: nothing is selected, or the only selected target is
the bootstrap and it declares no gate by that clause's name. Every other selected target is one whose
declarations cannot be read, and an unreadable target **stays governed** — so a clause still grades
it. That is computed rather than assumed, and it answers differently the day each target has a
checkout.

### The selection freezes here

```
<run>/units/01/selection
```

Authorising writes the selected set down. **That record is what makes a line *removed* from
`units/NN/targets` visible** — the selection file cannot show an absence, and a second record can.
Adding a line is caught either way; deleting one was caught by nothing at all until this existed.

The lines, not a digest of them: a digest answers *something moved* where a diff answers *what*, and
the second is the question a person asks. Sorted, because §2.3 calls it a set — the same two targets
in another order are the same selection, and a refusal that fired on that would teach people to
ignore refusals.

Authorising again over an unchanged selection is not a change and does not refuse. Authorising over a
moved one exits 10 and does **not** re-freeze: quietly recording the new set would let the selection
be edited after the moment it was fixed, which is the entire thing the freeze exists to stop.

**It was called `authorised-targets` until now.** That name said who allowed the selection, which
`policy` already answers, and it read as a third kind of grant. A run authorised under the old name
is read rather than refused — silently, because this file is asked for three times a command and a
note that fires that often is one people learn to skip.

**Who is authoritative moves here.** Before authorisation the selection file is the answer to *what
does this run touch*. After it, the frozen record is, and the live file's authority ends.

**`complete` does not read the frozen record.** It reads the live file, through the same
`refuse_unselectable` guard `targets` and `authorise` use — so an edit is refused rather than graded,
but the two answers are compared only by `authorise`, at exit 10. Closing that gap is a stage that
does not exist; naming it is what this paragraph is for.

**The same honest limit as policy and the charter.** The frozen record is a file the worker can write
as the same user, and deleting it silently un-freezes the run — the next authorise records the new
set as if it were the first. Nothing here stops that. What it buys is that no *accident* moves a
selection after it was fixed, and that a moved one is visible to anything that reads both.

### Two conditions are consumed, not computed

Condition 3 is `underived_gates`, which `check` already reports. Condition 4 is `is_authorised`,
through the read-side check. Authorisation asks neither question a second time — a third writing of
either is the tell that the boundary is wrong.

**Condition 1 asks, then blocks.** An introduced clause is a bar nobody authorised. The stage reads
every answer first, asks about each clause no named hand has said yes to, and stops at 11 with each
one named. It never proceeds on a bar the run wrote itself.

**Condition 2 collapses into it.** No judge exists, so nothing reaches the semantic path: every
clause the mechanical path cannot establish arrives as introduced instead. The gate therefore blocks
more often than it eventually will, never less. Nothing durable records the ambiguity, because there
is nothing yet that could answer it.

### Who may answer, and what a yes is

A line in `.foundry/practice` names who may answer: `authorise <hand>...`. More lines add hands. It is
read at the run's base, as grants are, so a worker's own commit names nobody. Names compare in any case,
so `Pat` at the base and `pat` on a comment are one hand.

**A yes is one whole line, `yes <question>`**, where the question is `run.stage.clause`. The question
prints the line fenced, so a copy is exact:

````
May this clause exist? Nothing derives it: ` <text> `.

A hand named in `.foundry/practice` authorises it with this line alone:

```
yes <run>.authorisation.<clause>
```

Delete the line before delivery to withdraw it.
````

**The clause prints as one span**, its fence a backtick longer than any run inside it, since whoever
wrote the item may have written the clause. A mention or a link in it renders as code.

**A completion yes names its commit: `yes <question> <commit>`.** It is the full commit, as
`git rev-parse` prints it: 40 or 64 hex digits in lower case. Each stage has one shape. An
authorisation question with a commit after it is no yes. A completion question with none is *no
commit named*.

The commit is compared as text with the commit being graded. **A commit, never a tree**, as every row
in the ledger is keyed. So a rebase that keeps the tree asks again, and a short sha names no commit.
A moved head meets nothing, and `deliver` refuses with the line for the new head.

**A clause the panel proposed takes a no as well: `no <question>`, one whole line.** It is read as a
yes is: from a named hand, never an account `speaker` names, dated strictly after its question, with
the same trims. **A no wins over any yes, from one hand or two, until it is deleted.** A struck clause
binds nothing in this run. `authorise` stops waiting on it, it lacks nothing at the grade, `judged`
passes its bench over, and it is never under *met*. The judge's brief names it after the charter, as
no part of the bar, since a no never changes the file. Only such a question takes one: a no to any
other is *no whole-line yes*, as it always was.

**Its question says more.** Between the first line and the yes line, in the order the members sat:
each member who proposed it and their lines, each objection and unknown that names no proposal, and
each proposal that did not enter, with its lines and why. **Each member's line is printed as read,
indented four spaces**, so it renders as code, and no member can open a line with a marker floor
reads. Each member's name and each why print as a span, as the clause does. After the yes line it
ends:

````
Or a hand strikes it from this run with this line alone:

```
no <run>.authorisation.<clause>
```

A no strikes it whatever yes stands beside it. Delete a yes before delivery to withdraw it. A no holds until it is deleted.
````

The words are fixed once the run is shaped, so a resume asks the same question and never meets 17. A
clause no member proposed keeps the words above, with no no line.

**`source ask completion` keeps the caller's words and ends them with floor's paragraph.** That never
holds a commit, so the question never moves with the head:

```
A hand named in `.foundry/practice` says it is met with one line: `yes <run>.completion.<clause>`, a space, and the full commit they read. Delete the line before delivery to withdraw it.
```

Every answer on the item is read once. A line is a yes only when all of these hold:

| It must | Or it is |
|---|---|
| come from a hand the base names | read past |
| not come from an account `speaker` names: floor's now, or the first author of any of its questions here | skipped |
| sit in a comment with no line starting `floor-<word>: ` | skipped, with its whole comment |
| answer a question `speaker` lists | *a question nobody asked* |
| be dated strictly after that question was first asked | *before its question* |
| be exactly `yes <question>`, or at completion `yes <question> <commit>`, once spaces and a carriage return at either end, one pair of backticks and the first word's case are set aside | *no whole-line yes* |
| at completion, name a commit after the question | *no commit named* |

No question opens or closes a window over the others, so questions asked back to back are each
answerable. A no, a quote reply, whose line starts with `>`, and a yes followed by a tab and a no are
none of them a yes.

**A named hand's comment that authorises nothing writes a row in the ledger**, `answer.unread`: who
wrote it, when, and the reason in italics above. `status` prints it. It is never a note on the item,
because a note there is how floor once read its own words as a yes, #373. **Two stay silent**: a stamped
comment, dropped before floor learns who wrote it, and a hand skipped as a `speaker` account.

**Each yes and each no floor hears where it acts writes `answer.heard`**, beside `answer.unread`. Its
fields are who, `0`, when, and the line. Each row is written once, so a yes heard at `deliver` and
again at `merge` is one row. **No reader decides from a row.** Each hears the source again, so a yes
or a no deleted since reads as gone.

`source receive <stage> <clause>` hears the same way and prints the yes it heard: who, when and the
line. At completion it writes the `human` row **at the commit each yes names, never the head**, once
each. A yes to the authorisation question never completes a clause, because the question carries its
stage.

Every reader that decides whether a yes stands hears the item once, before it grades. It hears only
when the charter holds a clause nothing derived:

| Reader | Hears | Records |
|---|---|---|
| `authorise` | before it asks | yes |
| `source receive` | always | yes |
| `complete` | before it grades | no: it keeps no record |
| `status` | once the run and what ran are printed | no: it keeps no record |
| `deliver` | after its grant and its ancestry | yes |
| `merge` | after its grant and its source, as whoever is signed in | yes |
| `judged` | when the panel proposed a clause, before it asks any judge | yes |
| a pass at a `judged` stop | when the panel proposed a clause, before the ledger decides | yes |

**`judged` hears only when a `shape.proposal` row says a clause entered**, since only then can a hand
have struck one, so a run nobody shaped hears nowhere new. It hears in its own shell, and stops with
20, 27, 49, 50 or 51 as any hearing does. A no it acted on and a person later deleted leaves its
`answer.heard` row, which explains the bench `judged` skipped. `deliver` then refuses at 15, and a
person runs `judged` in the run. **A pass at a `judged` stop hears on the same terms.** It hears in a
capture whose code it reads, and a refusal there is a stop at `judged`, resumed and counted.

**Floor refuses when nobody may answer**, before it asks anything, and at every read. With no hand named
it exits 49. When every hand named is an account it skips, it exits 51 if every one wrote its questions,
and 50 otherwise, naming each hand and why. A source nobody can ask is 20. `complete`, `status`,
`deliver` and `merge` stop with the same codes. **`merge` asks for its source first**, so one missing
is 3 there, before any hearing.

A pass lets the item go at 49 and 51, whose fix is a line at the base, and resumes 50, whose fix is on
the host. **At `open` it waits on 11, 47, uncounted**, since a named hand can answer. **At `deliver`
it resumes 20 and 50, as it resumes 19.** Each resume counts toward `FOUNDRY_PASS_TRIES`, so a host
never fixed ends at 46.

**`merge` reads the item as whoever is signed in.** Floor skips its own account. So a hand who
answered, and runs `merge` on their own login, has their yes skipped. That is 15, or 50 when they are
the only hand, and 50 names a fix that is not theirs. The hand who answered runs `merge` from floor's
account, or another named hand answers.

**What this cannot hold.** A hand is a name the source reports; floor cannot prove who typed it, #156.
A proposer is a name the environment gives, `FOUNDRY_WORKER`, and floor cannot prove that either. A
false one now strikes a member from a panel at `introduce`. Before, it could only lose a verdict.
A second worker introducing the same words is no proposer, so it may judge a clause it also proposed.
A `proposer` record written by hand leaves its member's seat standing, and `check` never asks whether
a proposer holds one.
The panel is asked whether or not a yes stands, so a withdrawn clause can spend a member's rounds. A
clause introduced after `open` is never asked, since only `authorise` asks. A pass then waits at
`deliver` on a person nobody asked, #1080. A completion question asked
before its closing paragraph existed reads as other words when asked again: 17. A `Judged` clause
introduced before a bench existed has no panel, and reads `unmet` until it is introduced again. An
edit keeps a comment's author and time, so an account that may edit a hand's comment can make it a yes.
The forge dates a comment to the second, so a yes in its question's own second is not heard. A reply that
pastes only the fenced line above a no reads as a yes; pasting the whole question carries floor's stamp,
and is skipped. A question deleted and asked again starts its bound again, and a whole paste of it left
behind becomes its first marker, so the pasting hand reads as a `speaker` until it goes.
`source receive authorisation` prints each yes to a struck clause's question and exits 0, so beside a
no it reads as answered: the no binds, and that verb does not say so. A hand who struck a clause and
runs `merge` on their own login is floor's account there, so the strike goes unheard and `merge`
refuses.

---

## The work source

Where a work item comes from, where a delivery is reported, and where a human is asked.

Six verbs, and **transport is nearly all they are**. What an item means is planning's. What an
answer means belongs to the stage that asked — this carries the words and reads none of them.

| Verb | Carries | Refuses |
|---|---|---|
| `read` | the item's words, into the run | a second, different item |
| `publish` | this run's delivery, and the word it answers the item with | a second, different branch |
| `ask` | a question about one clause | the same question in other words |
| `receive` | every answer line on the item, `<who>\t<when>\t<words>`, but a stamped comment's | an answer handed to it |
| `speaker` | the account floor writes as now, then each question's first author, the question and when | nothing: one that cannot say exits 3 |
| `claim` | that one host started | a second host |

**`who` and `when` are the source's own record, never text.** Every `<when>` is UTC to the second,
`YYYY-MM-DDTHH:MM:SSZ`, as a forge writes it, and two compare as text. A line with no `who`, or a time in
any other shape, is dropped and said, and the rest are still read. **A source that knows neither verb is
refused by name, 27**, in the one place core asks for either, and a `speaker` that cannot say stops the
read at 20.

**A run that recorded its repository refuses every `source` verb at 6 outside it**, before the source
is asked, and names both repositories. Asked from another checkout, that checkout's source answered
for the run, and a delivery it took was one `deliver` later returned without asking. #1132.

### An absence is observed, never assumed

*The item is not there* and *the source could not be asked* are different answers, and each has its
own code — 1 and 20. `gh` exits 1 for both, so the adapter asks a second question: a repository
cannot be absent and an issue can.

**A GitHub remote on a machine with no `gh` is answered by nothing.** A directory has never heard of
Issues, so its *nothing there* would be a fact nobody observed. Every verb exits 3 and names `gh`,
and floor reads that 3 as 20 on `read`, 19 on a delivery and 1 on `ask`.

**`gh` is still not a floor dependency.** A GitHub remote needs `gh`, or `FOUNDRY_SOURCE` naming the
directory adapter, `lib/source-dir.sh`. *Two adapters*, below, says how the resolver chooses.

### There is no parameter for what a human supplies

`read` names an item and never says what it holds. `receive` names an item and never says what came
back. That is `evidence record`'s shape one stage over: a worker produces a human's answer only
by writing it where a human's answer lives, and §2.5 already says what that gap is worth.

The source returns every line, a no as plainly as a yes, because deciding which one it is belongs to
whoever asked. `source receive` prints only the yes it heard, and nothing, exit 1, when it heard none.

### A question is derived, never issued

```
question = run + stage + clause
```

| Term | Is | So an answer cannot |
|---|---|---|
| `run` | the run that asked, unique over all time | reach a later run |
| `stage` | the reader — `authorisation` or `completion` | satisfy a clause whose existence it authorised |
| `clause` | its text, so an edit is a new clause | answer a requirement that has since changed |

A resumed run recomputes all three and finds what it already asked, so **nothing holds a list of
outstanding questions.** Such a list is the parallel ledger the charter refuses, and the source is
where the question already lives.


### A delivery's identity is kept, a question's is derived

`run + stage + clause` recomputes, so a resumed run finds its own question and nothing holds a list.
A pull request URL does not recompute — the source assigns it. So the run records it at `publish` and
answers from that before asking.

Not a cache. A delivery's *state* goes stale and floor never asks for it; its *identity* is fixed at
birth. Asking again was the original decision, and it fails on a source that is truthful and still
cannot answer: GitHub's body index is eventually consistent, so *nothing yet* reads as *nothing at
all* — and that is what opens a second delivery.

### Nothing here authorises anything

An answer arriving widens no allowlist, moves no clause and selects no target. An introduced clause
still blocks, with the clause named, whether the source holds a yes, a no or nothing at all.

A work source is not a target either. An item naming a repository is advisory — that repository is
authorised by a human or not at all.

**And advice may not name the repository the item was filed in.** The bootstrap authorises that one
wherever the run stands, so advice alone would have selected it and nothing would have said so.
`targets add` with no arguments refuses at **28** and names the path that still works.

A human typing `targets add <repo> <ref>` is not advice, and it holds. Self-hosting is exactly this
shape done deliberately: Foundry's own items are filed where its own work lands.

The adapter is what knows. `source-github.sh` answers `where` with the repository it read from; a
directory has none, so a run on that source is not refused here at all. **What nothing can name,
nothing can refuse.**

### A claim says a host started, never that it may

Two machines reading the same issue list both see item 7, and both are right. Nothing above the
source can settle which one runs it, because nothing above the source is shared.

So the claim lives where the item does. `claim` takes it for this host or exits **30** and names
who holds it; `release` gives it back, and only to the host that took it.

**A `claim` the source could not be asked exits 20 instead, and names nobody.** A container signed
in to `gh` and not to git cannot push the ref, and that used to leave by 30 — *held*, with no holder
to print. A worker reading that stands down from work nothing was doing.

**It names the cure as well, the way `join.sh` does — when git's own words name the cause.** For a
push that went over https, *could not read Username* gets the helper to add, and *Authentication
failed* or a 403 gets `gh auth status`. **Any other failure is named and left without a cure**,
because a cure for a cause nobody saw sends the reader the wrong way. So is a claim that lost a
race.

The forge is where the push went, read with `--push`, so a push URL or a rewrite counts and the
fetch URL never stands in. Its userinfo never appears. It never prints `gh auth setup-git`, which
discards every helper set before its own.

**Three limits.** The push runs in the C locale so its words can be read, and so the fault line is
English on every host. `--add` cannot displace a helper earlier in the list that answers with a
stale credential. And `gh auth status` speaks for `gh`, not for a helper git used instead.

**In a container the printed `--global` lasts as long as the container.** `floor:host` hands git
its credential without writing that file.

**`release` does not make that distinction yet.** `source-github.sh` returns 4 when the fetch could
not run, when the delete had no credential, and when the claim is genuinely another host's;
`run.sh` reads every one of them as *not this host's to release*, exit **30**. So on this verb an
unreachable source still wears another host's claim, which is the fault the 20 door closed on
`claim`. Fixing it is its own change.

**Bare `claim` lacks that door too.** A keep that cannot read the source, or whose renewal push is
refused, answers 0, so a claim may be lost and nothing says so. #1018 owns it.

**Which of the two a refused push is, the remote decides.** A push that lost a race and a push with
no credential exit alike, so the ref is read back before either name is used: a claim that is there
and is another host's is **30**, and a remote that answers nothing is **20**. Losing a race still
names the winner.

| Adapter | Compare-and-swap |
|---|---|
| a directory | `mkdir` — it makes the directory or it fails |
| GitHub | creating a ref, which the server refuses if it exists |

Both are one step at the far end. Neither reads-then-writes, which is the shape that loses a race.

**A claim grants nothing.** It does not widen the allowlist, select a target or satisfy a clause —
`policy` is still empty after one. It answers *who started*, and every question about *who may* is
still answered where it was before.

**Not proved by a race.** The property is `mkdir` being one step, which POSIX gives. Racing two
processes inside a suite is expensive and flaky, so the suite drives the sequence instead — take,
refuse, release, refuse — and says so rather than reporting a race that never ran.

**A dead host loses its claim without anyone acting.** A claim carries the moment it was stamped, and
one older than `FOUNDRY_CLAIM_TTL` — an hour by default — is taken by the next host, which says whose
it was and how long it went quiet.

**The holder claiming again is the renewal.** No heartbeat, and so no daemon: a run that keeps working
keeps its claim, and every verb is a natural place to say so. Each adapter renews through its own
compare-and-swap — `mkdir` fails and the owner rewrites in place, and a ref moves only under a
lease on the tip it read. So a renewal that lands after a release makes nothing.

**A keep asks whose claim it is before its age.** `claim` with no item keeps the one this run
holds. If another host took it, the answer is 30 and a `claim.lost` line, however young the claim.
Either answer is marked in the run, so the hook asks the source once a window, never once a tool use.

**Working is as exclusive as the keep, and no more.** `gates`, `judged` and `deliver` ask the keep
before they start. An item another host holds answers 30 and names the holder. **Two cases go on:**
a source the keep cannot read, because a local grade must never wait on a network, and an item
nobody holds. A run holding no item says that nothing it does is exclusive.

**A loss stands for a third of the window**, even once the holder lets go. If nobody holds the item
then, the answer says so and names `claim <item>`. A remote that cannot be asked is never *nobody*:
the GitHub adapter answers 3 for it, and the item reads as held by someone the source could not name.

**A host is a machine and a home.** A claim goes under `<machine>/<home>`, where the home's name is
a token it makes once and keeps in `host-name`, beside `runs/`. Never its path. So two homes on one
machine are two hosts, and one item is never taken by both.

**The name a claim goes under is the run's.** A pass writes it into the run when its claim lands. A
person's run takes it the first time the source answers, when the claim is under one of this host's
names. So a run carried to another machine, or graded in a container that starts under a new host
name, still holds its own claim. Bound to another host's item, it keeps no name, and the work is
refused.

**Two definitions, and nothing else decides either.** The item a run holds is the one a read bound,
else the one its pass began. The name it claims under is its own, else this host's. Every claim,
keep and release asks those two.

**A claim taken before claims named the home carries the machine's name alone.** A run on this
machine adopts it, and so could a run in another home on the same machine. Such a claim ages out
within one window.

**A run with no holder that moves before the source first answers is not covered.** Its claim is
under neither of this host's names, so its keep refuses it, and once the window passes a pass may
take its item into a second run. Only a person's run, or one from before claims named the home, can
be in that state.

**The name is a record, not a credential.** It is a file in the run, so a worker that writes the
holder's name there passes the keep, as one that set its host name always could. #156 owns the
actor, and #419 a control the worker cannot rewrite.

**Two clocks, and nothing reconciles them.** The stamp is the holder's; the age is the reader's
arithmetic. Hosts far out of step will disagree about what is dead, and floor neither detects that
nor claims to.

**A claim floor cannot age is never broken.** A record from before the stamp existed holds two fields,
and unknown is not stale — so it blocks until a person clears it. That is the one case the expiry
does not cover, and it is the safe half.

### What a pass may take

**A line of the practice and a mark a person put on.** `run.sh offer` reads
`offer <label> <who may put it on> ...` from `.foundry/practice`. It asks the source to `find` the open
items carrying that label, and who put it on each, and when. It prints them oldest mark first.

**The repository offers, and a pass takes.** Practice lines grant verbs — `deliver`, `merge`, and now
`offer` — and the verb a person reaches for is the line's own word.

**The line is read at `origin/HEAD`**, where the default branch stood at the last fetch. A worker's
commit moves `HEAD` and never that, so it grants nothing. A hand that rewrites the ref does reach it,
and that is the actor question #156 owns. `run.sh offer` reads the line where the last fetch left it.
A pass fetches first, below, so a person's change reaches the next pass that selects.

**A line must name a hand.** One naming none would take a label anyone put on, and an issue form can
put a label on every issue it opens. No fetched default branch, no line, or no hand, and nothing is
offered, and it says which.

A label no event names is dropped and said, and so is one put on by a hand the rule does not name.
So is one whose time is not UTC to the second, `YYYY-MM-DDTHH:MM:SSZ`, before any pass can claim it.
The offer sorts by that time as text, and a pass stamps it as when the work was asked for. **Floor
never puts the label on.**

**An item a request is open for is not offered**, and that is said too. The request is its work,
waiting on review. Its claim ages out while it waits, and a second host took the item again, #1025.
The source says which item each open request answers. GitHub's list is read up to 500 requests, and
one that fills that is refused, since gh may have stopped short.

With one shared account, the name an event gives is the account's, not a person's. So the mark is a
record, not a control, until a worker has its own identity.

**`run.sh pass` takes the first of them this host can claim, and carries it to a request.** An item
another host holds is passed over and said, and so is one a run here already works on. When every
item is, that is exit 30. A run a pass began is carried on first, below. A run a person began is left
alone, exit 43: every verb a pass calls reads the active run first. Nothing offered is exit 42, with the
reason. **Once a pass begins its run, every verb it calls reads that run**, whatever the checkout
points at by then, and an item with no words is titled by its id.

**A pass fetches the default branch before it selects, and only then.** It asks origin which branch
is its default and fetches that branch alone. It never writes `origin/HEAD`. That ref is a person's,
so when origin names another branch the pass starts nothing new, 53, and names both. A fetch that
fails starts nothing new either, 52.

**Then the checkout moves to the fetched tip, by a fast-forward or not at all.** It must be on the
default branch, holding nothing uncommitted. Untracked files count too, since the detector reads a
`Makefile` or `.foundry/gates` wherever it stands. A detached checkout, another branch, work nobody
committed, or a commit the tip lacks is exit 54. The line names which. Floor never resets, merges
or stashes, so a person clears it. The new run begins at the fetched tip, where the rule was read.

**The move follows git's own order: the tree first, then the branch.** The branch moves only while
it still names the commit read. When git refuses either step, that is 54 too, with git's own words.
A tree whose branch would not follow goes back. One that cannot go back is 54 saying so, since the
checkout is then not as it was. A commit landing in the checkout before the run is made is 54 as
well. The run would begin where its rule was not read.

**The run this checkout points at never moves.** The door carries it on first, and a resume never
fetches, so it keeps its base and its bar. A run whose pointer a person cleared is not carried on,
so the checkout can move under it. If the move changed a file its bar is read from, derive and the
grade refuse it. The host is checked before the fetch and again before the move. A pass that slept
and lost the host moves nothing.

Each call to origin is bounded. HTTP gives up on a transfer under 1000 bytes a second for a minute.
ssh runs with `BatchMode=yes`, a 30-second connect timeout and a 15-second keepalive, added to the ssh
the host names. Those are OpenSSH's options, so plink refuses them. Nothing prompts, though a
credential helper that opens a window can still wait for a person. **What it costs:** one fetch per
pass that selects. A host on a detached or non-default checkout takes no new work.

**One live pass per host, taken at the door.** A claim from the same host renews, so two passes in
two checkouts on one host could both take one item. The door keeps them apart. A host is one home on
one machine, and its live pass holds the newest number in the home's `pass/` directory.

Before it reads the offer or any run, a pass looks at the newest number, takes the next one with a
single `ln`, and lists the numbers again:

| It finds | It does |
|---|---|
| the newest mark younger than three of its writer's beats | exits 43, naming the mark, its age and its side name |
| the number it wanted already taken, or a later one on the second look | exits 43: another pass won |
| its `ln` failed and nothing is there | exits 3, a fault, and never as if it lost |
| an aged mark, or one that says `ended` | takes the next number, and leaves the old one where it is |

**The mark is beaten from the take until the pass exits**, when it says `ended`. A run the pass
begins or resumes is beaten by the same beat. **Before each verb, the pass checks the newest number
is still its own**, by the side name beside it, and stops with 43 when it is not. **A mark nobody can
read** holds the host for three beats from its side name, and a pass that finds one with no side name
adds a `.found` one, so no person has to clear it. A winner removes numbers below its own whose side
names are a day old.

**What the door cannot see.** A command or a shaping still running after its pass was killed, which
#1046 owns: a shaping left running writes attempt rows and can ask a member the next wake recorded. A
reused process id, which keeps a dead pass's mark fresh until it goes. And a machine that slept past
three beats: a second pass starts, and one in the same checkout can resume the live pass's own run,
so two passes work one workspace for up to one verb. That verb can be a resume's own tail. The pass
that slept may then let go of the run the new holder works, and remove the checkout's pointer. The
next wake passes the item over as underway, until a person acts.

**Every wake is recorded, whether or not a run is made.** `wakes` in floor's home gets two lines per
pass, each appended whole: `woke` first, and `ended` at exit with what the pass met and its code.
`process=` pairs them, with other passes' lines between. The trigger names four fields in
`FOUNDRY_WAKE`, one token each: `mechanism=`, `cadence=`, `identity=` and `stops=`. Floor adds
`command=`, the host command's first word and never its arguments. A field nobody named reads
`unnamed`. `FOUNDRY_WAKE` is read once and unset, so no gate or judge sees it, and `pass.began` and
`pass.resumed` carry the same fields. `pass.began` and the `ended` line also carry `rule-at=`: the
commit the pass read its rule at. A pass that stopped before reading one says `none`.

| `read=` | Where the pass ended |
|---|---|
| `live:<number>` | the door found a live mark, 43 |
| `lost:<number>` | the take or the read lost, 43 |
| `fault` | the take failed with no rival, 3 |
| `no-source` | the host names no work source, 3 |
| `superseded:<number>` | a newer pass took the host, 43; mid-claim it reads `superseded` |
| `unfetched` | the default branch could not be fetched, 52 |
| `default-differs` | origin's default is not the branch `origin/HEAD` names, 53 |
| `in-the-way:<what>` | the checkout could not fast-forward: `detached`, `branch`, `unclean`, `diverged`, `unmoved` or `stranded`. A commit that landed before the run is `moved`. 54 |
| `nothing-offered` | nothing was offered, 42 |
| `all-held` | every item offered was held or underway, 30 |
| `source-unasked` | the source could not be asked, 20 |
| `offer-failed:<code>` | the offer could not be read |
| `left-alone:<run>` | a pass at work or a person's run was left alone, 43 |
| `named-let-go:<run>` | `FOUNDRY_RUN` names a run a pass let go, 43 |
| `resumed:<run>` | it resumed a run |
| `took:<item>` | it took an item |
| `no-second:<item>` | it took an item, read no second from its line, and began no run, 2 |
| `no-hand:<item>` | it took an item, read no hand from its line, and began no run, 2 |

**An open `woke` is a pass at work or one that died**, and the host mark says which. A pass killed
outright never writes its `ended`. A pass with no work source still records its wake, and ends
`no-source`.

**A host with no timer of its own can use `bin/wake.sh <seconds>`.** It runs `run.sh pass`, waits,
and runs it again, until `wake.stop` appears in floor's home. It looks for that file before each
pass. It keeps nothing and holds no lock. The host names the cadence, and there is no default. A
cadence past the claim window is refused, exit 2, since a claim would lapse between two passes. It
runs in a checkout it can write, never floor's read-only `/src`, and refuses anything else with 3.
cron, a systemd timer or a container loop need nothing from floor but `run.sh pass`.

**The host names the command that does the work, in `FOUNDRY_PASS_COMMAND`.** Floor names no
harness. The pass opens the run's workspace on this checkout's own target, which needs nobody's
grant, and runs the command there. A step that refuses is a stop the run records. It hands over three
things and no others:

| | |
|---|---|
| `FOUNDRY_PASS_ITEM` | the item it took |
| `FOUNDRY_PASS_WORKSPACE` | the checkout to work in |
| `FOUNDRY_PASS_ITEM_FILE` | a file holding the item's own words, as the run read them |

**The command runs as a worker.** `FOUNDRY_WORKER` is the host's word for it, or `pass` when the host
names none. Who selected the run is not handed over: it is stamped already, and a worker holding the
name could act in that person's place.

**Neither the selection nor the pin leaves floor's own shell.** The pass never exports them, so the
command, each gate and each judge run as they would outside a pass. Exported, the pin once reached
floor's own suite when it ran as a gate, and the suite wrote into the pass's run.

It reads back the command's exit and the run's record, never what the command printed. No command
set is exit 44, and a command that fails is 45. Either way the run records why it stopped, and with
which code: `pass.stopped why=deliver code=18`.

**A pass at work says so.** As soon as its run exists, a pass writes the time and its beat into
`pass.alive` every `FOUNDRY_PASS_BEAT` seconds, sixty by default. A second pass could find the run
without its mark only in the few forks between. Each write lands whole, and the mark goes when the
pass exits. A second pass on this host meets the host mark at the door first, and exits 43 there. One
that took the host past an aged mark reaches this mark next: younger than three of its writer's
beats, it says a pass is at work in this run, and leaves the run alone, 43. The claim cannot tell
the two apart, because it renews for any pass holding the run's name.

**The beat holds none of the pass's output**, so a caller reading a pass to its end waits for the
pass and nothing else, even a pass killed outright. That covers descriptors 0 to 9, as far as POSIX
sh can name them; one above 9 is still held. They are closed on a subshell around the beat, never on
the function call: there, dash keeps a copy of each for as long as the function runs. **It is stopped
with a signal it cannot ignore**, so a pass started with TERM ignored still ends.

**A mark nobody can age reads as live.** Leaving a dead run costs a wake. Resuming a live one puts
two workers in one workspace. **What the mark cannot see:** a command, a shaping, a grade or a judgement
still running after its pass was killed, which #1046 owns. A reused process id keeps a dead pass's mark
fresh, so on one host every wake leaves that run alone until the id goes.

**A pass carries on a run a pass began, before it takes anything new.** The run's own record decides,
read in this order:

| The run | The pass |
|---|---|
| a pass at work in it | leaves it, 43 |
| no line a pass wrote | a person's run: leaves it, 43 |
| its last pass delivered, or let it go | lets it go, and takes what is offered |
| a request for its item open on another branch | writes `pass.left why=requested`, lets it go, and takes what is offered |
| its item claimed by another host | writes `pass.left why=held`, lets it go, and takes what is offered |
| a source nobody could ask for the claim | exits 20, and writes nothing |
| anything else | resumes it |

**Letting go moves the checkout's pointer and keeps the claim**, so the item stops on this host. Under
`FOUNDRY_RUN` the pointer cannot move, so the pass says to unset it, 43.

**A resume says so before any step**, on every wake: `pass.resumed`, naming the line it carries on
from. It reads the item if no read landed, and opens the work without selecting its target twice.
After a failed command or failed gates it acts again. At a `judged` stop, the ledger decides:

| At a `judged` stop, at this commit | The pass |
|---|---|
| a member deadlocked, or could not be reached | `pass.left why=deadlock` or `why=unavailable`, 48 |
| a member refused | acts again, until that member's revise rounds are spent: `pass.left why=rounds`, 48 |
| a member has not answered | asks it, and only it |
| every member approved | goes on to the request |

**The pass hears first there, when the panel proposed a clause**, as `judged` does, and records what
it heard. It hears in a capture whose code it reads. A refusal on the way is a stop at `judged`,
resumed and counted. **A clause a hand struck is passed over**: its refusals spend no rounds, and its
deadlock or silence lets nothing go.

**Revise rounds are counted per member and clause**, against that member's `rounds` line, or three
where the charter has none.

**`deliver`'s code says who can answer it.** These wait on a person: 15, 18, 32, 57 and 58. <!-- routed: wait -->
The pass then waits with `pass.waiting why=deliver`, and exits 47. 19 is a send that failed, sent
again next wake. **20 and 50 are resumed there too.** A source nobody could ask, and floor on a
hand's account, are each fixed on the host. Nothing in the run can answer the rest, so the run is
let go with `pass.left why=deliver`, and the pass takes what is offered.
**These are let go:** 1, 2, 3, 5, 6, 10, 13, 16, 17, 27, 30, 33, 49 and 51, and a code no `exit` names. <!-- routed: let go -->
`bin/routed.sh` reads both lines and holds them to the runner: a code it finds in neither, or in no
arm, fails it. A host with no command leaves a run waiting too, 44.

**The pass shapes before it opens the work.** It runs `charter shape` between `charter derive` and
`open`, on every wake that starts the run over. On a run already shaped, that asks nobody and writes
nothing. A refused contribution is the member's, and nothing in the run can answer it:
`pass.left why=shape code=56`, 48. Any other code is `pass.stopped why=shape`, which the next wake
starts over and counts. So a member missing past `FOUNDRY_PASS_TRIES` wakes ends the item at 46, its
claim held.

**Opening the work, 11 is a wait**: `pass.waiting why=workspace code=11`, 47, never counted.
`authorise` reaches 11 only once the hearing passed and each question was put, so a named hand can
answer. The answer resumes the same run. The next wake derives, shapes, which asks nobody, and opens,
and `authorise` hears the yes or the no. The checkout still points at the run, so no second run is
made.

**49 and 51 let the item go**: `pass.left why=workspace code=49`, or `code=51`. Only a line at the base
answers either, and only a new run reads the base. 50 is resumed like every other stop there, because
its fix is on the host, and the bound counts each resume.

**What shaping costs a pass.** Each wake that opens work checks out the base once more, to learn
whether it names a member. Nothing records that. A member missing for two wakes spends two resumes. A
run a pass began before shaping shipped, and past `open`, is never shaped: it resumes from its line.

**`run.sh release <item>` does not end that run.** It frees the claim alone. The checkout still points
at the run, so the next wake resumes it and claims the item again. Only a pass letting the run go ends
it, by the table above: its last line delivered or let it go, another host holds the item, or a request
for it is open elsewhere. Once a pass has let the run go, `release` frees the item, and the next run is
shaped.

**A wait is never counted, and every other resume is.** `FOUNDRY_PASS_TRIES` bounds them, five by
default. Past it the pass writes `pass.left why=tries`, 46. A wake killed partway still counts,
because its line was written first. A home that cannot take that line stops the wake before any
step, 3, and a count nobody could read is past the bound. While the home stays that way, every wake
stops there, and the claim the door renewed keeps the item on this host, uncounted, as a wait does. Revise rounds are resumes too, so a
`rounds` limit above the bound is never reached.

**What the bound costs:** a run that needs more than five resumes stops, even if each one moved it
forward. `run.sh release <item>` on this host frees the item, and the next wake takes it into a new
run. **A run waiting on a person holds this host**: every wake exits 47 and takes no other work. That
holds at `open` as at `deliver`. A named hand's silence on a clause asked there stalls the checkout,
not only the run.

**A read that fails after the run is made is a stop.** The pass writes `pass.began` before it reads
the item a second time, and a read that fails then is `why=read`. #1026. A run whose pointer could
not be written stops earlier, at 41, before any pass line.

**Nothing keeps the claim while the command runs.** The keep fires from floor's own verbs and from
the harness hook. A command that runs past a third of `FOUNDRY_CLAIM_TTL` should run `run.sh claim`
from its workspace, or another host's pass may take the item.

**Then the bar, the judges, and the request.** The pass runs `gates`, then `judged` when the charter
names a judge, then `deliver`. It stops at the first that does not pass, with that verb's own code,
and the run records which. Delivery needs the practice's standing `deliver` line, as it always has.

**The run answers to the person who put the label on, from the second it went on.** A container
names nobody, and a run nobody selected may never deliver. So the pass stamps the label's applier and
that second in `authority`, as *Who the run answers to* says.

### Two adapters, because one proves nothing

| Adapter | Needs | Holds |
|---|---|---|
| `lib/source-dir.sh` | `sh` | files a person opens in an editor |
| `lib/source-github.sh` | `gh` | issues, and comments under them |
| `lib/source-read-only.sh` | `sh` | the same files, and no way to write to them |

`lib/source.sh` chooses between them, and those three files are the only ones in floor that may know
where a work item lives. Nothing above them learns which answered: the run records the item's id and
the item's own words, so a run carried to a machine with neither installed still means what it meant.

**It chooses on every call, by `origin`.** *The remote is GitHub* when `git remote get-url origin`
prints a URL holding `github.com`. That remote is the GitHub adapter's when `gh` is on the path, and
nobody's when it is not: every verb exits 3 and names `gh`. Every other remote is the directory's.

**`serves` reads the sign-in, and routing does not.** It asks `gh api user`, which answers only when
the account `gh` would use does, and that reaches the network, so a router asking it would pay a call
on every verb. A signed-out `gh` is refused inside the adapter instead, and `read` and `publish`
refuse in `gh`'s own words. `join.sh` asks `serves` once, before any run, and refuses a host it
answers 3 for: no `gh`, or a `gh api user` that failed. A network fault there reads the same, and
running `join.sh` again is the cure for both.

**What it cannot see.** A GitHub reached through an alias, or on a host not named `github.com`, reads
as not GitHub, so the directory answers it and nothing is said. A grant can name such a remote, and
`deliver` there still delivers into a directory and reports success.

`FOUNDRY_SOURCE` names another adapter, and naming `lib/source-dir.sh` there is the one way a
directory answers a remote the resolver reads as GitHub. `FOUNDRY_SOURCE_DIR` moves the directory
one, which otherwise sits in the Foundry home.

**A source may be less than four verbs.** `source-read-only.sh` answers `read` and refuses everything
else at exit 2, which floor reports as **27** — *this source can only be read*. That is a different
fact from 20, which is a source nobody could reach.

It exists because the shape is real: an issue tracker nobody may post to, an export, a file someone
handed you. A run reads its item and works; it blocks the moment it needs to ask, and the refusal
names the source rather than a fault to retry.

`source.sh` never chooses it. A repository opts in by naming it in `FOUNDRY_SOURCE`, because a source
that cannot be asked is a decision rather than a fallback.

**The directory adapter's answers are files a person writes.** Any file under `answers/<item>/`, one
answer a line: who, a tab, when, a tab, and the words. It records when it first put each question in
`questions/<item>/<question>.when`, and a question put before that time was kept is listed once an ask
in the same words records one. The question says to answer with the line alone; on this source a bare
line names nobody, so it is dropped and said.

**What this does not prove.** The second adapter has been driven only by a stand-in on the path,
never by the service — so its own conventions run for real and the service's do not. The stand-in
answers the two `--jq` reads by emulating them from their own words, so it sees a changed expression,
and it cannot see whether the service agrees. Both reads were measured live instead: 28 September,
`gh` 2.94.0, on #128 and #373. `source-github.sh` says what each returned, beside `comments_read`. No
live read has met a quoted or pasted marker.

**Who answered is the source's to say, and a hand's to be.** A comment is attributed by the forge's own
author field, and a directory line by its first field. Floor compares that name with the hands the base
names and hears nobody else. It cannot prove who typed it: #156.

---

## Every harness read in floor's core

**Every one of them is one harness's.** Listed here because #711 asks whether a second could ever be
reached, and nobody could answer without reading the source.

**The table is the list, and it used to carry a count as well.** The count said twelve, over six
rows — two units wearing one number. **It was right when it was written** and counted call sites in
core, which `tests/run.sh` says in its own words. There are twenty-two of those today.

**The check beside it counts filenames, and there are six.** So the page and the check that guards
it answered different questions, and only one of them could go red.

A row is added when a read is. Nothing has to remember to move a number.

| Read | Where | For |
|---|---|---|
| `.claude-plugin/plugin.json` | `bin/run.sh`, `lib/plugins.sh` | a plugin's own version |
| `.claude-plugin/marketplace.json` | `lib/plugins.sh` | what a checkout ships |
| `~/.claude/settings.json` | `bin/join.sh` | which plugins this host enabled |
| `<repository>/.claude/settings.json` | `lib/plugins.sh` | which marketplace that repository declared |
| `~/.claude/plugins/known_marketplaces.json` | `lib/plugins.sh` | where a plugin came from |
| `~/.claude/plugins/installed_plugins.json` | `lib/plugins.sh` | what version is installed |
| `.claude/rules` | `bin/join.sh` | which skills a repository's rules name |

**`CLAUDE_CONFIG_DIR` overrides the home in three of them**, which is the harness's own way of
moving its state. Floor honours it and owns none of it.

### Which would move for a second harness

**All of them.** There is no read here that a different harness would leave alone.

| Kind | Why it moves |
|---|---|
| the manifest layout | a second harness keeps manifests somewhere of its own |
| the harness's own state | a different program, a different place |
| a repository's rules | the folder is named for the harness that reads it |

**That is the finding, not a complaint.** Floor is useful today because it speaks one harness
fluently. A seam here costs a second implementation to prove, and there is one harness.

**One read is not like the others.** `bin/run.sh` reads `.claude-plugin/plugin.json` to learn
floor's own version. It is floor asking about floor, through a layout the harness chose.

---

## Every setting floor reads

Sixteen, and the page named seven of them a paragraph at a time. **Absent is the ordinary path** — the
column says what happens then, because that is the case almost every reader is in.

| Setting | Absent | Set |
|---|---|---|
| `FOUNDRY_HOME` | runs live under `$HOME/.foundry` | they live where it says |
| `FOUNDRY_RUN` | the pointer in the git directory decides | that run, and no other |
| `FOUNDRY_WHO` | a run made by hand answers to `git config user.email` | it answers instead. A pass never reads it: see *Who the run answers to* |
| `FOUNDRY_WORKER` | the record leaves the field out | it names what produced the work |
| `FOUNDRY_SOURCE` | the source is read from the target | it names one |
| `FOUNDRY_SOURCE_DIR` | a directory source reads the repository | it reads that directory |
| `FOUNDRY_CLAIM_TTL` | a claim is held until released | it expires after that long |
| `FOUNDRY_CLAIM_FLOOR` | a claim is kept once it is a third of the window old | it is kept at that share instead |
| `FOUNDRY_PASS_COMMAND` | a pass begins its run and stops, 44 | the pass runs it in the workspace |
| `FOUNDRY_PASS_BEAT` | a pass at work beats every sixty seconds | it beats that often; anything but one to four digits is named, and sixty kept |
| `FOUNDRY_PASS_TRIES` | a run is resumed five times before it is let go, 46 | that many; anything but one to four digits is named, and five kept |
| `FOUNDRY_WAKE` | a wake's four fields read `unnamed` in the host record | a trigger names its mechanism, cadence, identity and what stops it |
| `FOUNDRY_QUIET_DAYS` | `settled` names a run nothing touched for two days | it uses that many days |
| `FOUNDRY_BRIEF`, `FOUNDRY_RECEIPT` | nothing — floor sets these when it runs a judge | an adapter reads and writes them |
| `FOUNDRY_UNDER` | `run.began` records `under=nothing` | it records what the host stated, as one token |

**Two more are not settings. They are replacement.**

| Setting | Replaces |
|---|---|
| `FOUNDRY_GATES` | the script that reads a gate declaration |
| `FOUNDRY_JUDGED` | the script that reads a judged declaration |

Each names a script floor runs instead of its own. **A repository pointing one at its own script
owns what a clause means, where a pin comes from, and who may judge.** `.foundry/gates` and
`.foundry/judged` are then a default rather than a contract.

**What a replacement takes on.** Floor checks a declaration against what the resolver returned, and
it cannot check the resolver. So the bar a run is graded against is whatever that script says it is,
and nothing outside the repository can tell. A panel verdict here read that as a way to forge a bar
and be self-consistent about it, which is exactly right.

**That is the price of the seam, and it is deliberate.** A repository that writes its own resolver
has chosen to own the meaning of its own bar. One that does not touch these two never meets the
question.

---

## Which run is active

```
FOUNDRY_RUN set?   → that run
a pointer here?    → the run it names
otherwise          → none, and `path` exits 1
```

The pointer lives in the git directory, so it is never committed and needs no gitignore entry. A
git worktree gets its own git directory, so it gets its own pointer.

**That is the whole answer to two runs on one machine.** Parallel runs are parallel worktrees. No
lock file, no scheduler.

Two machines share no git directory, so they share nothing here. What they do share is the work
source, which is where the claim lives.

---

## What kernel sees

kernel resolves memory from `FOUNDRY_RUN` and from nothing else:

```
FOUNDRY_RUN set?  → $FOUNDRY_RUN/memory
git branch?       → .claude/memory/<branch>     unchanged
otherwise         → .claude/memory              unchanged
```

One variable is the whole handshake. kernel never learns where floor keeps a run and never calls
floor, so each plugin still works with the other uninstalled.

**The cost is real.** A hook cannot export a variable into the session that started it. So a run
found through the pointer is a run kernel cannot see, and memory keeps resolving by branch. floor
says so at session start rather than letting you assume otherwise:

```bash
export FOUNDRY_RUN=$(sh bin/run.sh path)
```

---

## Saying something in public

`bin/say.sh` renders one comment from named fields. It holds no credential and calls no `gh` — it
prints a body, or it refuses.

    sh bin/say.sh --kind finding --subject '#416' --was proposed --now approved                   --because 'two readers agreed' --next 'merge it' --evidence 507a735 < thread.txt

**A comment is an interface, never a log.** Three separate documents already said so — this
README's own brief skill, `product:cycle`, and a goal record — and a worker still published twelve
kilobytes of session ids, token counts and a duplicated transcript to a public thread. **Guidance
was in three places and it failed.** So this takes fields, and nothing reaches the body that was
not named.

| It refuses | Because |
|---|---|
| 2 | a field is missing, or the kind is not `finding`, `decision` or `closure` |
| 50 | a finding with no delta. That is a status line, and status lines filled the thread |
| 51 | a key already on the thread. Stdin **is** the thread — a file beside the run is one the same worker writes |
| 52 | a session id, a token count or a transcript. Named field shapes, never a regex over prose |
| 53 | evidence naming `none`, `pending` or a dash |
| 54 | over 180 words or 1,200 characters. **Last, never first** — noise compressed to fit still fails the rows above |

**The key is derived, never given.** A caller that picks its own key publishes the same thing twice
by picking twice.

**The render is fixed on purpose.** The repository's `bin/comments.sh` reads the public thread back
and re-runs **three** of these on what landed — the character limit, the log shapes and the marker.
It cannot re-run the rest: the word limit, the kind, the delta and the evidence are inputs, and a
body does not carry them back.

**Three more things it does not do**, each found by a reader who did not write it:

| | |
|---|---|
| a comment is editable | every wall guards creation. Post a clean body, then edit it |
| ten legal comments are the original twelve kilobytes | the limit is per comment, and volume is not bounded |
| nothing schedules the live read | the gate runs the suite. Reading the real thread is a person's command |

### What this cannot do

**It cannot stop a caller running `gh` directly.** It holds no credential and the caller does. Two
architecture consultations at maximum effort said the same thing from opposite directions: the only
control that binds is a comment credential the automated worker cannot reach, held by a person.

So the honest tally is three layers and one gap:

| | Gives |
|---|---|
| this script | every call through it is checked |
| a `PreToolUse` hook | closes the easy path. **Lint** — the worker can edit the hook |
| `bin/comments.sh` | reads the thread back. **Detection after disclosure**, not prevention |
| a credential a person holds | not built, and the only one that binds. #419 owns it |

---

## Install

Needs: Claude Code CLI, `sh`, `awk`, `git`. No Python, no Node, no `jq`.

```
/plugin marketplace add attac-t/the-foundry
/plugin install floor@the-foundry
```

**A worker has no slash commands.** The same two are `claude plugin marketplace add attac-t/the-foundry` and
`claude plugin install floor@the-foundry`.

**A host started with `bin/host.sh --worker` and a keys volume needs neither.** Its first start
installs floor, and whatever else the checkout enables, into that volume. `floor:host` says how.

Standalone. Pairs with kernel, which is where the memory rung lives.

If it cannot run, it says so at the top of the next session. Silence means it is working.

---

## Where it runs

| Platform | Shell | Home |
|---|---|---|
| macOS, Linux | `sh` | `$HOME/.foundry` |
| Windows | the Git Bash Claude Code starts there | `$HOME/.foundry`, which Git Bash sets |

Git Bash and native Windows disagree about what a path looks like. That is a runtime concern, and
it stays one: **no file a run writes may hold a machine-local absolute path.** There is no
exception. The pointer holds a run id, not a path, and the home is an environment variable.

---

## Tests

```bash
bash tests/run.sh
```

**On Windows, grade it under WSL from the Linux disk.** Starting a process costs about 80 ms under
Git Bash and about 1 ms under Linux, and this suite starts a great many. **The gap is two orders
of magnitude** — the same suite runs in under a minute on ext4 and takes over an hour on a Windows
path. Measure your own host before you trust either figure.

```bash
mkdir -p ~/wsl-tmp && export TMPDIR=~/wsl-tmp
git clone /mnt/c/path/to/the-foundry ~/floor
bash ~/floor/plugins/floor/tests/run.sh
```

Clone to ext4 first. Grading over `/mnt/c` hands most of the win straight back.

**Home, not `/tmp`.** That directory is emptied on every boot, and the audit puts its trees under
`${TMPDIR:-/tmp}` — so both the clone and `TMPDIR` have to move, or a reboot takes the run.

**The pass count is not the same on every platform, and that is not a fault.** A check the
filesystem cannot answer stands down and prints `n/a`; so does one needing a tool the box has not
got. Read `failed` and `skipped`, which mean the same thing everywhere.

Every suite, then a deliberate break for every rule that matters. Each one must turn a suite red, and
the run says so if a break failed to apply — a mutation that changed nothing proves nothing.

**A break whose `sed` changes nothing stops the audit before any break runs.** `tests/applies.sh`
replays each declaration with drivers that only apply and compare. It names each whose `sed` fails,
prints nothing or changes nothing, and each it could not replay. A `wreck` break carries a function,
not a `sed`, so it is left to the audit. The audit asks the check once it is asked to run, and stops
there, so a stale break costs seconds rather than the hours before its turn.

```bash
bash tests/applies.sh
```

**Each break names the check that killed it.** Every suite runs under fail-fast, so one check answers,
and `lib.sh` hands over its name rather than the audit cutting one out of a message:

```
  ok    a runner that ignores FOUNDRY_HOME is caught — killed by [home follows FOUNDRY_HOME]
```

**A break whose record cannot say which rule it broke fails the audit.** Three ways it cannot.
Nothing answered, so the red came from a `skip` at the tally, or a suite that died first. A setup would not build, which a suite
reports with `broke`. Or several answered, which means fail-fast is not reaching that suite and the
first of them is being recorded as the one. Every audit before this read all three as a catch.

**Breaks that share a killing check are listed at the end, and nothing fails on them.** One of each
group proves nothing the other did not. A break that breaks something fundamental dies at the first
check that touches it. No aiming of its `sed` changes that. A checkpoint per break would.

**A runner break runs its killer's case alone first.** `tests/killer-cases.tsv` names one case for
each break, by its tag. It is the case whose check first went red for that break in a full audit.
The audit runs that case with every other case skipped. It runs the whole suite only when the case
misses. A break with no row runs the whole suite, as every break did before.

```bash
bash tests/model.sh --only a_run_is_read_in_one_status
```

**Alone, a case makes what an earlier case would have left it.** Each thing it makes prints a line
that starts with `made`. The whole suite makes nothing, so a case that loses what an earlier one left
still goes red there.

**Each case in the table runs alone and clean once, before any break.** One that fails is named, and
its breaks run the whole suite. A case run alone gets five times its clean time, and never less than
two minutes. If the clock runs out there, the whole suite decides.

**One slot in ten also runs the whole suite.** The tree's commit picks which ones. A sampled break
its case caught and the whole suite missed turns the audit red: an earlier case hid it. A sample of
none is red too. The verdict says `killed alone by` when the case decided it.

**Outside the sampled tenth, a break hidden that way reads `ok`.** Its case catches it alone, and
the whole suite never runs to show the case that hides it. That is a known gap, and #1116 owns it.

`model.sh` calls the runner. `install.sh` reads the command out of `hooks/hooks.json` and hands it
to a shell — because a suite that calls the scripts itself proves only that the scripts work, never
that the wiring does, which is where kernel and signal both failed.

### One case, one mutant, one assertion

Every case runs inside `tests/run.sh` above. Name a few to work on one:

```bash
bash tests/run.sh --case-smoke no-ancestor adopt-base
```

**A red suite says something noticed, never that this rule was noticed.** A break that trips an
unrelated check reads exactly like the break that was caught. Each one pays for a whole suite to
find that out.

A case names three things. The state it starts from, the body it runs, and the one assertion its
mutant must flip.

The clean runner builds that state. It is restored to one pathname, because a run records absolute
paths. A case starts immediately before the operation its mutant changes, never after it.

The mutant is a git patch. It must apply once, refuse a second application, and reverse to a
byte-identical file.

The mutant is caught only when its own assertion flips. Anything else red beside it is not a kill.

`tests/cases.sh` holds the cases and the bindings. `tests/mutants/` holds the patches.

**Eight cases exist, and the audit above still runs every break.** Nothing was moved out of it,
so each of the eight is still a `sed` break as well. This is the seam, proved on eight — not the
rebuilt audit.

Two limits, written down.

**A mutant is credited when its assertion flips, never when it flips for the declared reason.** An
exit code that is no longer 4 does not say the guard is gone.

**The eight were chosen because they could be made hermetic.** The hard remainder is every check
that guards on a handle an earlier case left behind. None of those is proved.

---

*One attempt. One record.*
