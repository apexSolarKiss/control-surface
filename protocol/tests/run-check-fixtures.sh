#!/usr/bin/env bash
# protocol/tests/run-check-fixtures.sh — durable, map-driven fixtures for protocol/check.sh.
# NO hardcoded workspace paths. Builds a REAL temporary owner repo (so SHARED_BLOCK_PIN references a real owner commit),
# real synthetic consumer repos, and exercises every checker mode with positive controls + negative rejection paths.
# Requires: jq, python3, python3 `jsonschema`, git.
#
# Usage:  bash protocol/tests/run-check-fixtures.sh [OUTPUT_REPORT.md]
#   OUTPUT_REPORT.md  optional path for the run report (PR/ecology evidence; NOT committed here). Default: a temp file.
#   env REAL_ECOLOGY_MAP=<map.json>  optional: require --all to pass with the real owner and all consumers.
#                                    Skipped by default so the durable runner stays path-free.
set -u
REPO="$(cd "$(dirname "$0")/../.." && pwd)"          # tests/ is protocol/tests/ -> repo root is ../..
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cs-fixtures.XXXXXX")"
OUT="${1:-$WORK/CHECK-FIXTURE-RESULTS.md}"
CORE="control-surface method-ASK design-system-ASK personal-context-system ASK"
trap 'rm -rf "$WORK"' EXIT

for dep in jq python3 git; do command -v "$dep" >/dev/null 2>&1 || { echo "MISSING DEP: $dep"; exit 2; }; done
python3 -c "import jsonschema" 2>/dev/null || { echo "MISSING DEP: python3 jsonschema"; exit 2; }

# ---- build a REAL temporary owner repo from the live repo's owner files ----
OWNER="$WORK/owner"; mkdir -p "$OWNER/tools/read"
( cd "$REPO" && cp -R protocol AGENTS.md README.md templates docs prompts "$OWNER/" && cp tools/read/declared.json "$OWNER/tools/read/" ) || exit 2
( cd "$OWNER" && git init -q && git config user.email t@t && git config user.name t && git checkout -q -b main \
  && git add -A && git commit -qm "owner snapshot" )
OWNER_PIN=$(git -C "$OWNER" rev-parse HEAD)
OWNER_BARE="$WORK/owner.git"; git init -q --bare "$OWNER_BARE"; ( cd "$OWNER" && git remote add origin "$OWNER_BARE" && git push -q origin main )
CHECK="$OWNER/protocol/check.sh"
PROCEDURE_REL=protocol/procedures/handoffs-and-transcripts.md
SHAREDF="$OWNER/protocol/AGENTS.shared.md"; FRAGF="$OWNER/protocol/fragments/standing-upstream-conformance-grant.md"

pbody(){ awk -v p="$1" 'index($0,"<!-- BEGIN profile-body: "p" -->"){f=1;next} index($0,"<!-- END profile-body: "p" -->"){f=0} f' "$OWNER/protocol/profiles/$1.md"; }

# build_consumer NAME  "profs|-"  grant(y/n)  surface  pin
build_consumer(){
  local name="$1" profs="$2" grant="$3" surf="$4" pin="$5"
  local d="$WORK/consumers/$name" b="$WORK/consumers/$name.git"
  rm -rf "$d" "$b"; mkdir -p "$d"
  git init -q --bare "$b"; git init -q "$d"; ( cd "$d" && git config user.email t@t && git config user.name t && git checkout -q -b main )
  {
    echo "# AGENTS.md"
    echo "<!-- BEGIN carrier-metadata -->"
    echo "CARRIER_TYPE: resolved-local"
    echo "SHARED_BLOCK_SOURCE: apexSolarKiss/control-surface/protocol/AGENTS.shared.md"
    echo "SHARED_BLOCK_PIN: $pin"
    if [ "$profs" = "-" ]; then echo "PROFILES: []"; else echo "PROFILES: [$(echo $profs | tr ' ' ',')]"; fi
    if [ "$grant" = "y" ]; then echo "GRANT_FRAGMENT: standing-upstream-conformance-grant@$pin"; else echo "GRANT_FRAGMENT: none"; fi
    echo "OPERATING_SURFACE: $surf"
    echo "<!-- END carrier-metadata -->"
    echo "<!-- BEGIN shared: AGENTS.shared.md -->"; cat "$SHAREDF"; echo "<!-- END shared -->"
    if [ "$profs" != "-" ]; then for p in $profs; do echo "<!-- BEGIN profile: $p -->"; pbody "$p"; echo "<!-- END profile: $p -->"; done; fi
    if [ "$grant" = "y" ]; then echo "<!-- BEGIN grant: standing-upstream-conformance-grant -->"; cat "$FRAGF"; echo "<!-- END grant -->"; fi
    echo "<!-- BEGIN local-delta -->"; echo "## Required Reading — repo-local delta"; echo "- README.md"; echo "<!-- END local-delta -->"
  } > "$d/AGENTS.md"
  mkdir -p "$d/$(dirname "$PROCEDURE_REL")"
  cp "$OWNER/$PROCEDURE_REL" "$d/$PROCEDURE_REL"
  ( cd "$d" && git add AGENTS.md "$PROCEDURE_REL" && git commit -qm init && git remote add origin "$b" && git push -q origin main )
}

# consumer-map entry
entry(){ # name surface — control-surface routes to the REAL owner root (dogfoods the consumer contract)
  local p; if [ "$1" = "control-surface" ]; then p="$OWNER"; else p="$WORK/consumers/$1"; fi
  printf '"%s": {"path":"%s","ref":"origin/main","operating_surface":"%s"}' "$1" "$p" "$2"
}
surf_of(){ case "$1" in pipeline|urban-observatory) echo separately-operated;; *) echo direct-core;; esac; }
pin_of(){ case "$1" in control-surface) echo self-resolving-owner-root;; *) echo "$OWNER_PIN";; esac; }
profs_of(){ case "$1" in pipeline|urban-observatory) echo "advisor-project-surface";; *) echo "core-ecology";; esac; }
grant_of(){ case "$1" in pipeline|urban-observatory) echo y;; *) echo n;; esac; }

# ---- build the ecology: control-surface = the REAL owner root (validated below); synthetic consumers for the rest ----
for n in method-ASK design-system-ASK personal-context-system ASK pipeline urban-observatory; do
  build_consumer "$n" "$(profs_of "$n")" "$(grant_of "$n")" "$(surf_of "$n")" "$(pin_of "$n")"
done

# maps
allc=$(for n in $CORE pipeline urban-observatory; do entry "$n" "$(surf_of "$n")"; echo ,; done | sed '$s/,$//')
printf '{ "consumers": { %s } }\n' "$allc" > "$WORK/map-all.json"
wavec=$(for n in pipeline urban-observatory; do entry "$n" separately-operated; echo ,; done | sed '$s/,$//')
printf '{ "wave_consumers":["pipeline","urban-observatory"], "excluded": { %s }, "consumers": { %s } }\n' \
  "$(for n in $CORE; do printf '"%s":{"reason":"direct-core reset in a later wave"},' "$n"; done | sed 's/,$//')" "$wavec" > "$WORK/map-wave.json"

# ---- record harness ----
{ echo "# check.sh — reproducible fixture results"; echo; echo "Owner pin: \`$OWNER_PIN\` (temp owner repo). Positive controls exercise every mode; each negative asserts its intended diagnostic. Fixtures are temporary.";
  echo; echo "| fixture | mode | exit | want | expected diagnostic | result |"; echo "|---|---|---|---|---|---|"; } > "$OUT"
PASSES=0; FAILS=0
record(){ # desc  expect_rc  expect_diag  cmd...
  local desc="$1" erc="$2" ediag="$3"; shift 3
  local o rc; o=$("$@" 2>&1); rc=$?
  local hit="n/a"; [ -n "$ediag" ] && { echo "$o" | grep -qF "$ediag" && hit="found" || hit="MISSING"; }
  local pass="FAIL"; { [ "$rc" = "$erc" ] && { [ -z "$ediag" ] || [ "$hit" = "found" ]; }; } && pass="PASS"
  [ "$pass" = "PASS" ] && PASSES=$((PASSES+1)) || FAILS=$((FAILS+1))
  local mode; mode=$(printf '%s ' "$@" | grep -oE '\-\-(local|wave|all)' | head -1); [ -n "$mode" ] || mode="--"
  printf "| %-44s | %s | %s | %s | %s | %s |\n" "$desc" "$mode" "$rc" "$erc" "${ediag:-—}" "$pass" >> "$OUT"
  printf "  %-44s rc=%s(want %s) diag=%s -> %s\n" "$desc" "$rc" "$erc" "$hit" "$pass"
}
runlocal(){ ( cd "$1" && bash protocol/check.sh --local ); }
runmode(){ ( CS_FIXTURE_ROOT="$WORK" GIT_ALLOW_PROTOCOL=file bash "$CHECK" "$1" "$2" ); }
owner_copy(){ local d="$WORK/$1"; rm -rf "$d"; cp -R "$OWNER" "$d"; echo "$d"; }
# mutate a consumer's committed AGENTS.md in place (perl expr), commit, push
mutate_consumer(){ local name="$1" expr="$2"; local d="$WORK/consumers/$name"; ( cd "$d" && perl -0pi -e "$expr" AGENTS.md && git commit -qam mut && git push -q -f origin main ); }
one_wave_map(){ # named surface — complete wave: named in wave, ALL other applicable consumers excluded-with-reason
  local named="$1" surf="$2" excl=""
  for n in $CORE pipeline urban-observatory; do [ "$n" = "$named" ] && continue; excl="$excl\"$n\":{\"reason\":\"out of scope for this single-consumer fixture\"},"; done
  excl="${excl%,}"
  printf '{ "wave_consumers":["%s"], "excluded":{ %s }, "consumers": { %s } }\n' "$named" "$excl" "$(entry "$named" "$surf")"; }

# ---- POSITIVE CONTROLS (every mode) ----
record "POS --local (owner)"                         0 "ALL CHECKS PASSED" runlocal "$OWNER"
record "POS --wave (AP+UO resolved, core excluded)"     0 "ALL CHECKS PASSED" runmode --wave "$WORK/map-wave.json"
record "POS --all (whole ecology resolved)"          0 "ALL CHECKS PASSED" runmode --all "$WORK/map-all.json"
method_ref=$(git -C "$WORK/consumers/method-ASK" rev-parse HEAD)
one_wave_map method-ASK direct-core | jq --arg ref "$method_ref" '.consumers["method-ASK"].ref = $ref' > "$WORK/pinned.json"
record "POS --wave resolved commit and origin" 0 "method-ASK verified origin fixture/method-ASK, ref $method_ref resolved locally to $method_ref" runmode --wave "$WORK/pinned.json"

# A swap must identify both bad origins without reporting either row missing.
check_swap(){
  local log rc
  log=$(runmode "$1" "$2"); rc=$?
  printf '%s\n' "$log"
  [[ "$log" == *"$3: origin mismatch"* && "$log" == *"$4: origin mismatch"* && "$log" != *"absent from"* ]] || return 2
  return "$rc"
}

# Keep the files and operating classes identical. Only the identity should fail.
jq '.consumers["personal-context-system"].path = .consumers["method-ASK"].path' "$WORK/map-all.json" > "$WORK/duplicate.json"
record "NEG --all duplicate checkout" 1 "personal-context-system: duplicate Git repository" runmode --all "$WORK/duplicate.json"
ln -s "$WORK/consumers/method-ASK" "$WORK/alias"
jq --arg p "$WORK/alias" '.consumers["personal-context-system"].path = $p' "$WORK/map-all.json" > "$WORK/alias.json"
record "NEG --all symlink to same checkout" 1 "personal-context-system: duplicate Git repository" runmode --all "$WORK/alias.json"
jq '.consumers |= (.["method-ASK"].path as $m | .["method-ASK"].path = .["personal-context-system"].path | .["personal-context-system"].path = $m)' "$WORK/map-all.json" > "$WORK/swap.json"
record "NEG --all seven paths, two swapped" 1 "method-ASK: origin mismatch" check_swap --all "$WORK/swap.json" method-ASK personal-context-system
jq '.consumers |= (.pipeline.path as $p | .pipeline.path = .["urban-observatory"].path | .["urban-observatory"].path = $p)' "$WORK/map-wave.json" > "$WORK/swap-wave.json"
record "NEG --wave same-class swap" 1 "pipeline: origin mismatch" check_swap --wave "$WORK/swap-wave.json" pipeline urban-observatory
jq 'del(.excluded.ASK)' "$WORK/map-wave.json" > "$WORK/gap.json"
record "NEG --wave missing exclusion" 1 "applicable ASK neither in wave nor excluded-with-reason" runmode --wave "$WORK/gap.json"
jq '.consumers.pipeline.carrier_disposition = "held"' "$WORK/map-wave.json" > "$WORK/held.json"
record "NEG --wave held stays unresolved" 1 "UNRESOLVED : pipeline: carrier_disposition=held" runmode --wave "$WORK/held.json"

# A separate clone has a distinct common directory, so URL checking matters.
git clone -q -b main "$WORK/consumers/method-ASK.git" "$WORK/second clone" || exit 2
one_wave_map personal-context-system direct-core | jq --arg p "$WORK/second clone" '.consumers["personal-context-system"].path = $p' > "$WORK/clone.json"
record "NEG --wave distinct clone of wrong origin" 1 "personal-context-system: origin mismatch" runmode --wave "$WORK/clone.json"

# Exercise the production URL check without contacting any network. An accepted
# spelling reaches fetch (blocked by file-only transport), a mismatch must not.
one_wave_map method-ASK direct-core > "$WORK/url.json"
url_probe(){
  local d="$WORK/consumers/method-ASK"
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.$1.insteadOf" GIT_CONFIG_VALUE_0="$d.git" \
    GIT_ALLOW_PROTOCOL=file CS_FIXTURE_ROOT= bash "$CHECK" --wave "$WORK/url.json"
}
for remote in https://github.com/apexSolarKiss/method-ASK.git git@github.com:apexSolarKiss/method-ASK ssh://git@github.com/apexSolarKiss/method-ASK.git; do
  record "POS accepted URL reaches blocked fetch ($remote)" 1 "method-ASK: git fetch failed" url_probe "$remote"
done
for remote in https://github.com/other/method-ASK.git https://github.com/apexSolarKiss/ASK.git https://example.invalid/apexSolarKiss/method-ASK.git; do
  record "NEG wrong effective origin ($remote)" 1 "method-ASK: origin mismatch" url_probe "$remote"
done

# A healthy destination alone must not satisfy a missing entry instruction.
d=$(owner_copy procedure-trigger)
for f in protocol/AGENTS.shared.md AGENTS.md; do
  perl -pi -e 's/Retrieve the transcript section before that judgment//g' "$d/$f"
done
record "NEG historical retrieval trigger removed, procedure intact" 1 "missing procedure retrieval instruction" runlocal "$d"
d=$(owner_copy procedure-read)
for f in protocol/AGENTS.shared.md AGENTS.md; do
  perl -pi -e 's/read \*\*Inbound Handoff TBI Marker\*\* in/see also **Inbound Handoff TBI Marker** in/' "$d/$f"
done
record "NEG handoff lookup becomes optional, path intact" 1 "missing procedure retrieval instruction" runlocal "$d"
# Remove one origin duty at a time from both resolved copies. Leave the installed
# procedure and its digest intact so only the missing activation can explain failure.
while IFS='|' read -r duty phrase; do
  d=$(owner_copy procedure-origin)
  for f in protocol/AGENTS.shared.md AGENTS.md; do
    ORIGIN_PHRASE="$phrase" perl -pi -e 's/\Q$ENV{ORIGIN_PHRASE}\E// if /^(On ASK.s approval|Before preparing or routing a handoff,)/' "$d/$f"
  done
  record "NEG origin trigger loses $duty" 1 "incomplete origin-side handoff trigger" runlocal "$d"
done <<'ORIGIN_DUTIES'
preparation|preparing or
routing| or routing
approval event|On ASK's approval of a recipient-facing handoff's substance,
immediate retrieval|immediately read the handoff section named below.
express hold|Unless ASK expressly holds routing,
immediate routing|aperture now
write jurisdiction|authorized ingress aperture
conditional return to ASK|or, if none exists, immediately return the exact recipient artifact to ASK for routing
creation|creating,
copy|copying
move|moving
designation change|changing its designation,
ORIGIN_DUTIES
d=$(owner_copy procedure-origin-decoy)
for f in protocol/AGENTS.shared.md AGENTS.md; do
  perl -0pi -e 's{^(On ASK.s approval[^\n]*\n\nBefore preparing or routing a handoff,[^\n]*)}{
    my $original = $1;
    (my $detached = $original) =~ s/closing an item, read/closing an item, use judgment.\n\nBackground reference: read/;
    "$detached\n\nPrevious wording:\n\n```\n$original\n```"
  }me' "$d/$f"
done
record "NEG detached origin lookup with intact same-section example" 1 "incomplete origin-side handoff trigger" runlocal "$d"
d=$(owner_copy procedure-inventory)
perl -pi -e 's/required protocol procedure// if /^declared downstream carrier classes/' "$d/prompts/cross-repo-propagation-wave.md"
record "NEG Profile B inventory omits required procedure" 1 "Profile B inventory omits the required procedure" runlocal "$d"
d=$(owner_copy procedure-digest)
printf '\n' >> "$d/$PROCEDURE_REL"
record "NEG procedure digest drift, entry intact" 1 "required procedure digest missing or mismatched" runlocal "$d"
d=$(owner_copy procedure-missing)
rm "$d/$PROCEDURE_REL"
record "NEG missing owner procedure" 1 "missing owner file" runlocal "$d"

# ---- LOCAL NEGATIVES (mutate an owner copy, run --local) ----
d=$(owner_copy L1); rm -f "$d/protocol/AGENTS.shared.md";                                                         record "NEG shared body removed" 1 "missing owner file" runlocal "$d"
d=$(owner_copy L2); perl -0pi -e "s/A verification statement is bounded by the evidence actually gathered/CORRUPT/" "$d/protocol/AGENTS.shared.md"; record "NEG shared rule body changed" 1 "root shared-block missing/DIFFERS" runlocal "$d"
d=$(owner_copy L3); for f in protocol/AGENTS.shared.md AGENTS.md; do sed -i.bak "/<!-- rule-id: scope-discipline -->/d" "$d/$f"; rm -f "$d/$f.bak"; done; record "NEG rule-id marker removed" 1 "rules missing marker" runlocal "$d"
d=$(owner_copy L3b); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/(<!-- rule-id: scope-discipline -->)/$1\n<!-- rule-id: not-declared-anywhere -->/' "$d/$f"; done; record "NEG new rule marker with no manifest row" 1 "orphan markers" runlocal "$d"
d=$(owner_copy L3c); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/(## Scope Discipline\n)/## Undeclared New Section\n\nbody\n\n---\n\n$1/' "$d/$f"; done; record "NEG new mapped H2 with no manifest rule" 1 "unmapped headings" runlocal "$d"
d=$(owner_copy L3d); perl -0pi -e 's/^### Shared execution-protocol architecture$/### Something Else/m' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses the protocol section" 1 "index template missing '### Shared execution-protocol architecture'" runlocal "$d"
d=$(owner_copy L3e); perl -0pi -e 's{apexSolarKiss/control-surface/prompts/cross-repo-propagation-wave\.md}{}' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses a protocol locator" 1 "index template missing locator(s)" runlocal "$d"
d=$(owner_copy L3f); perl -0pi -e 's/serial-delegated//g' "$d/prompts/cross-repo-propagation-wave.md"; record "NEG runbook loses an execution-topology token" 1 "execution-topology token(s) missing" runlocal "$d"
d=$(owner_copy L3g); perl -0pi -e 's/subagent_capability_check//g' "$d/prompts/cross-repo-propagation-wave.md"; record "NEG runbook loses the subagent-capability-check token" 1 "execution-topology token(s) missing" runlocal "$d"
# L3h/L3i target the BOOTSTRAP: these clauses MOVED there when #172 thinned the PI to the pre-retrieval floor.
# Mutating the PI template proved nothing once check 11 stopped reading it — the negative fixtures passed vacuously.
d=$(owner_copy L3h); perl -0pi -e 's/reported hash//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the reported-hash clause" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3i); perl -0pi -e 's/manual upload never bypasses a wall//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the wall sentence" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3j); perl -0pi -e 's/parent-direct-exception//g' "$d/prompts/cross-repo-propagation-wave.md"; record "NEG runbook loses parent-direct-exception mode" 1 "execution-topology token(s) missing" runlocal "$d"
# Exercise the candidate's local route and operative clauses. Decoy text outside its
# owning section must not rescue a removed obligation.
d=$(owner_copy wave-missing); rm "$d/prompts/cross-repo-propagation-wave.md"
record "NEG required wave runbook absent" 1 "wave runbook missing or outside checkout" runlocal "$d"
d=$(owner_copy wave-outside); rm "$d/prompts/cross-repo-propagation-wave.md"
ln -s "$OWNER/prompts/cross-repo-propagation-wave.md" "$d/prompts/cross-repo-propagation-wave.md"
record "NEG wave runbook resolves outside checkout" 1 "wave runbook missing or outside checkout" runlocal "$d"
d=$(owner_copy wave-link); perl -pi -e 's{\]\(\.\./AGENTS\.md#at-rest-gate\)}{](https://example.invalid/main/AGENTS.md#at-rest-gate)} if /^Before writing to a granted consumer/' "$d/prompts/cross-repo-propagation-wave.md"
record "NEG triage links to an external gate" 1 "wave runbook lacks local at-rest link" runlocal "$d"
d=$(owner_copy wave-hollow)
perl -pi -e 's/\*\*Human confirmation\*\* that the consumer.s affected surfaces are at rest, \*\*and machine evidence\*\*/Machine evidence/' "$d/AGENTS.md"
printf "\n## Unrelated prose\n**Human confirmation** that the consumer's affected surfaces are at rest, **and machine evidence**\n" >> "$d/AGENTS.md"
record "NEG human at-rest duty survives only in decoy prose" 1 "incomplete operative at-rest gate" runlocal "$d"
d=$(owner_copy wave-trigger); perl -pi -e 's/creates a re-sync obligation across multiple consumers/affects a repository/' "$d/AGENTS.md"
record "NEG wave trigger loses multi-consumer condition" 1 "incomplete wave trigger" runlocal "$d"
d=$(owner_copy wave-design-class)
perl -pi -e 's/a `design-system-ASK` vendored .*?; or // if /^When a merged upstream change/' "$d/AGENTS.md"
record "NEG design-system class missing from activation" 1 "incomplete wave trigger" runlocal "$d"
d=$(owner_copy wave-protocol-class)
perl -pi -e 's/; or a `control-surface` execution-protocol clause marked for downstream propagation// if /^When a merged upstream change/' "$d/AGENTS.md"
record "NEG execution-protocol class missing from activation" 1 "incomplete wave trigger" runlocal "$d"
d=$(owner_copy wave-single-consumer)
perl -pi -e 's/A worker assigned even one consumer of an existing wave follows the wave procedure\. // if /^Read the runbook/' "$d/AGENTS.md"
record "NEG single-consumer worker loses inherited duty" 1 "wave entry lacks single-consumer duty" runlocal "$d"
d=$(owner_copy wave-exception)
perl -pi -e 's/a local protocol exception requires interpretation; // if /^- \*\*AMBER\*\*/' "$d/prompts/cross-repo-propagation-wave.md"
record "NEG generic AMBER loses existing-exception interpretation" 1 "incomplete generic AMBER classification" runlocal "$d"
d=$(owner_copy wave-architecture)
perl -pi -e 's/or a clause/or (Profile B) a clause/ if /^- \*\*AMBER\*\*/' "$d/prompts/cross-repo-propagation-wave.md"
record "NEG generic AMBER architecture condition limited to Profile B" 1 "incomplete generic AMBER classification" runlocal "$d"
d=$(owner_copy wave-machine); perl -pi -e 's/no open PR touching the carriers; //' "$d/AGENTS.md"
record "NEG machine gate loses affected PR check" 1 "incomplete operative at-rest gate" runlocal "$d"
d=$(owner_copy wave-role); perl -pi -e 's/A census assignment is read-only and creates no worktree\. //' "$d/prompts/cross-repo-propagation-wave.md"
record "NEG worker assignment loses census boundary" 1 "incomplete worker assignment" runlocal "$d"
# L3k..L3p guard the #176 transport-discipline clauses plus the restored Stage-1 relay clause (L3k, L3o —
# revised 2026-07-29 with the review-window regression repair). Each removes ONE obligation independently, so a
# silent regression in any single clause fails on its own rather than hiding behind a sibling that is still present.
d=$(owner_copy L3k); perl -0pi -e 's/The relay is the request//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the relay-opens-review clause" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3l); perl -0pi -e 's/raw file bytes//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the raw-file-bytes rung" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3m); perl -0pi -e 's/exact bytes remain retrievable//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the exact-byte no-courier criterion" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3n); perl -0pi -e 's/connector-bounded alternate representation//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the one-alternate fallback cap" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3o); perl -0pi -e 's/Stage-1 readiness includes the minimum exact review object//g' "$d/docs/project-instantiation-workflow.md"; record "NEG instantiation loses the readiness-includes-object clause" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3p); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Bounded fallback\.\*\*//g' "$d/$f"; done; record "NEG shared canonical + root carrier lose the bounded-fallback clause" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"

# L3q..L3v guard the four-event handoff lifecycle (check 15). The positive half and the negative half are proven
# separately: removing an obligation must fail, AND reintroducing a feed-exit formulation must fail. A carrier that
# states the four events while stale "fed in = queue exit" prose survives elsewhere is the exact defect this corrects.
d=$(owner_copy L3q); perl -0pi -e 's/\*\*Four events, not two\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the four-event model" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3r); perl -0pi -e 's/queue exit occurs on recipient-side ingestion, not on the feed attempt//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the queue-exit-on-ingestion clause" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3s); perl -0pi -e 's/\*\*The queue is logical, not a folder\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the logical-queue clause" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3t); perl -0pi -e 's/\*\*Route on approval; feed\/ingest later\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the route-on-approval clause" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3u); perl -0pi -e 's/\*\*Four events, not two\.\*\*//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the four-event model" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3v); perl -0pi -e 's/queue exit occurs on recipient-side ingestion, not on the feed attempt/the item leaves the queue when it is fed in/g' "$d/$PROCEDURE_REL"; record "NEG feed-exit formulation reintroduced into the procedure" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3w); perl -0pi -e 's/LIFE-4b/LIFE-4z/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the LIFE-4b four-event row" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"

# L3x..L3ac guard the GENERATED advisor carrier and the manifest failure-mode classes. The owner rule staying complete
# while a generated bootstrap silently weakens is the failure this program exists to prevent, so each bootstrap
# obligation is removed independently rather than proven by the presence of a heading.
d=$(owner_copy L3x); perl -0pi -e 's/Route on approval; feed\/ingest later\.//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses route-on-approval timing" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3y); perl -0pi -e 's/never on the feed attempt//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the recipient-side-evidence clause" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3z); perl -0pi -e 's/relocation within the queue is not a lifecycle\s+event//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the logical-queue relocation clause" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3aa); perl -0pi -e 's/grants no new write\s+authority/grants broad authority/g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the no-new-write-authority boundary" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ab); perl -0pi -e 's/ASK separately controls when to feed the routed artifact//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses ASK's separate feed-timing control" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ac); perl -0pi -e 's/LIFE-4c/LIFE-4y/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the LIFE-4c route-on-approval row" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"
d=$(owner_copy L3ad); perl -0pi -e 's/routing collapsed into feeding; //g' "$d/protocol/manifest.json"; record "NEG manifest failure_mode loses the routing-collapsed-into-feeding class" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"

# L3ae..L3ag guard PROTO-3 executor-carrier delivery. This requirement was a real owner-registry OMISSION: it
# shipped in a deployed Instructions field, was absent from PROTO-1, and was therefore silently dropped when a
# bootstrap was generated from the incomplete registry. Both halves are guarded — the registry row AND the
# generated carrier — because either alone reproduces the original loss.
d=$(owner_copy L3ae); perl -0pi -e 's/PROTO-3/PROTO-9/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the PROTO-3 row" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"
d=$(owner_copy L3af); perl -0pi -e 's/Executor-carrier delivery//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the PROTO-3 requirement text" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"
# Anchor the mutation on an ASCII-only substring: perl's `.` matches one BYTE, so it cannot span the em dashes
# in "verify — do not assume —". A dot-wildcard pattern silently fails to substitute and the fixture then proves
# nothing. Mutating "the executor's carrier delivery" defeats check.sh's flattened bootstrap assertion.
d=$(owner_copy L3ag); perl -0pi -e "s/the executor's carrier delivery/the adapter/g" "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the PROTO-3 carrier-delivery step" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"

# L3ah..L3ap guard the ROUTED-INSTANCE LIFECYCLE that replaced the outgoing model (check 15). Two halves, proven
# separately: each new obligation must fail when removed, AND each outgoing formulation must fail when reintroduced.
# SCOPE OF PROOF: these fixtures prove CARRIER COVERAGE and stale-semantic rejection. Whether a real FROZEN
# `_STATE.md` actually blocks a live ingestion is an exercised acceptance test at each surface cutover, never
# inferred from a phrase-removal fixture passing here.
d=$(owner_copy L3ah); perl -0pi -e 's/the rename records it, it does not cause it//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses 'the rename records ingestion, it does not cause it'" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ai); perl -0pi -e 's/Closure and the terminal rename are one bounded operation//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the record+rename coupling" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3aj); perl -0pi -e 's/a bare exact path addressed to an active surface is a feed//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses by-reference feeding" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The wildcard-escape-hatch guard. Removing the bound leaves "structural artifacts are exempt" with nothing
# restricting WHICH artifacts qualify — the exact hole an unconditional `_`-prefix rule would have opened.
d=$(owner_copy L3ak); perl -0pi -e 's/A leading `_` alone confers no exemption\.//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the underscore-confers-nothing bound" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3al); perl -0pi -e 's/\*\*This lifecycle grammar is prospective\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the no-historical-normalization boundary" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# Reintroducing the OUTGOING model must fail even while every new clause is still present. Anchor on ASCII only:
# perl's `.` matches one BYTE and cannot span the em dashes in this prose.
d=$(owner_copy L3am); perl -0pi -e 's/the recipient surface reads the exact artifact into active context/the recipient surface takes it up/g' "$d/$PROCEDURE_REL"; record "NEG outgoing 'takes it up' reintroduced into the procedure" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3an); perl -0pi -e 's/-supersededA/-SUPERSEDED/g' "$d/$PROCEDURE_REL"; record "NEG outgoing uppercase -SUPERSEDED reintroduced into the procedure" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ao); perl -0pi -e 's/Disposition is not absorption, and the record is not optional//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses disposition-is-not-absorption" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The index template is the carrier that declares WHICH artifacts a surface treats as structural. Losing the
# declaration bound there reopens the wildcard on the deployment side even if the shared body still states it.
d=$(owner_copy L3ap); perl -0pi -e 's/a leading `_` alone confers nothing//g' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses the structural-declaration bound" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3aq); perl -0pi -e 's/disposition collapsed into absorption; //g' "$d/protocol/manifest.json"; record "NEG manifest failure_mode loses the disposition-collapsed-into-absorption class" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"

# L3ar..L3at guarded a PTX/TBI no-stacking prohibition that ASK has since WITHDRAWN: `-TBI` is an orthogonal
# terminal feed overlay, so a PTX may carry it. The prohibition is now itself a stale-semantic REJECT, and these
# three fixtures guard the replacement posture. The original defect they were written for still matters as
# history: the first draft of this unit shipped a marker-grammar sentence saying `-PTX` "precedes the lifecycle
# suffix" while the same body forbade the stacking two paragraphs later, and the suite passed because the
# assertion encoded the contradiction. The lesson survives the rule it was learned on.
d=$(owner_copy L3ar); perl -0pi -e 's/A `-PTX` \*\*may\*\* carry the overlay/A `-PTX` never carries the overlay/g' "$d/$PROCEDURE_REL"; record "NEG procedure loses PTX overlay eligibility" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The WITHDRAWN prohibition must now FAIL as stale semantics if any carrier reintroduces it.
d=$(owner_copy L3as); perl -0pi -e 's/(A `-PTX` \*\*may\*\* carry the overlay)/`-PTX` never combines with `-TBI`, `-ingested`, or any terminal disposition suffix. $1/' "$d/$PROCEDURE_REL"; record "NEG withdrawn PTX no-stacking prohibition reintroduced" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3at); perl -0pi -e 's/a -PTX treated as ineligible for the terminal -TBI feed overlay; //g' "$d/protocol/manifest.json"; record "NEG ptx-marker failure_mode loses the overlay-ineligibility class" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The overlay's own corrections: state-not-class discrimination, the role+prior-state gate, and the boundary split.
d=$(owner_copy L3aw); perl -0pi -e 's/the discriminator is the fresh-awaiting-first-ingestion \*\*state\*\*, not the artifact class//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the state-not-class discriminator" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ax); perl -0pi -e 's/\*\*An unresolved role or prior state is a stop condition\*\*/Removal-only is the safe default/g' "$d/$PROCEDURE_REL"; record "NEG unresolved role/state stops failing closed" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ay); perl -0pi -e 's/\*\*Two boundaries, not one\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the handoff/ingestion boundary split" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3az); perl -0pi -e 's/remove only -TBI; the underlying role and durable disposition survive unchanged//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the removal-only branch" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"

# L3bm..L3br guard Stage-1 relay, publication and direct execution across the review carriers (11 + 11b).
d=$(owner_copy L3bm); perl -0pi -e 's/(\*\*Review-window routing — the relay is the request\.\*\*)/$1 A pasted executor summary is not an implicit request for pre-PR advisor review./' "$d/protocol/AGENTS.shared.md"; record "NEG retired Stage-1 exclusion reintroduced into the shared canonical" 1 "retired Stage-1 exclusion reintroduced" runlocal "$d"
d=$(owner_copy L3bn); perl -0pi -e 's/(## Review windows)/$1\n\nASK reviews directly; you are not in that loop./' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG retired advisor exclusion reintroduced into the bootstrap template" 1 "retired Stage-1 exclusion reintroduced" runlocal "$d"
d=$(owner_copy L3bo); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Stage-1 readiness includes the minimum exact review object//g' "$d/$f"; done; record "NEG carriers lose the readiness-includes-publication clause" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"
d=$(owner_copy L3bp); perl -0pi -e 's/(\*\*Review-window routing — the relay is the request\.\*\*)/$1 Direct execution may also be elected made by not relaying./' "$d/protocol/AGENTS.shared.md"; record "NEG passive non-relay direct-execution semantics reintroduced" 1 "retired Stage-1 exclusion reintroduced" runlocal "$d"
d=$(owner_copy L3bq); perl -0pi -e 's/(Stage-1 review opens on ASK relay)/ASK reviews the diff (pre-commit window). $1/' "$d/docs/critique-protocol.md"; record "NEG retired first-line sentence reintroduced into the critique protocol" 1 "retired Stage-1 exclusion reintroduced" runlocal "$d"
d=$(owner_copy critique-relay); perl -0pi -e 's/Stage-1 review opens on ASK relay//g' "$d/docs/critique-protocol.md"; record "NEG critique loses the Stage-1 relay" 1 "critique-protocol:{Stage-1 review opens on ASK relay}" runlocal "$d"
d=$(owner_copy L3br); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Other narrowed envelopes — including `FYI` and `HOLD` — also suppress an advisor Stage-1 verdict, but they authorize no direct execution and no write\. //g' "$d/$f"; done; record "NEG carriers lose the FYI/HOLD authorize-nothing distinction" 1 "advisor-retrieval-contract clause(s) missing" runlocal "$d"

# 13b. A rule in the wrong section must not satisfy the isolation check.
d=$(owner_copy critique-ordinary); perl -0pi -e 's/Withhold peer drafts//g' "$d/docs/critique-protocol.md"; record "NEG ecology loses peer withholding" 1 "critique:ordinary:{Withhold peer drafts}" runlocal "$d"
d=$(owner_copy critique-isolated); perl -0pi -e 's/same mounted surface bootstrap//g; s/## Ordinary ecology reviews/$&\n\nsame mounted surface bootstrap/' "$d/docs/critique-protocol.md"; record "NEG bootstrap parity outside the isolated case" 1 "critique:isolated:{same mounted surface bootstrap}" runlocal "$d"
d=$(owner_copy critique-index); perl -0pi -e 's/Fetch the index live//g' "$d/docs/critique-protocol.md"; record "NEG isolation loses live index retrieval" 1 "critique:isolated:{Fetch the index live}" runlocal "$d"

# 13d. The same retired filename is valid in history and invalid in an active inventory.
d=$(owner_copy critique-history)
printf '\n## History\n\nRetired repo-critique-execution-prompt.md\n' >> "$d/README.md"
printf '\n- 2026-12-15_project_repo-critique-synthesis-advisor-gpt.md\n' >> "$d/docs/critique-protocol.md"
record "POS historical prompt and synthesis output" 0 "ALL CHECKS PASSED" runlocal "$d"
d=$(owner_copy critique-revived); touch "$d/prompts/ecology-critique-synthesis-prompt.md"
record "NEG revived ecology prompt" 1 "retired critique prompt in prompts/" runlocal "$d"
for file in README.md docs/project-instantiation-workflow.md docs/critique-protocol.md tools/read/declared.json docs/diagrams/control-surface_architecture-tree.source.js; do
  d=$(owner_copy critique-retired)
  perl -pi -e 's/repo-critique-initial-prompt\.md/repo-critique-execution-prompt.md/g' "$d/$file"
  record "NEG retired critique prompt in $file" 1 "retired critique prompt in $file" runlocal "$d"
done

# L3bs..L3co guard the P2-1 THROUGHPUT DISCIPLINE (check 11c): Issue B proportionality/termination and
# Issue C executor preflight. Guarded at two grains — headline anchors AND substantive phrases per
# obligation — with one fixture per guarded loss, so any single silent loss fails alone. In particular a
# heading may survive while its obligation is deleted (L3ci, L3ck, L3cl prove those losses fail alone), and
# the frozen-record threshold is guarded on all three carriers that deploy it (L3cm shared/root, L3cn
# advisor-bootstrap, L3co registry).
d=$(owner_copy L3bs); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/reversibility × blast radius × cost of error × decision relevance//g' "$d/$f"; done; record "NEG carriers lose the proportionality formula" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bt); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/never waives an ASK-owned authorization gate//g' "$d/$f"; done; record "NEG carriers lose the no-waiver gate list" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bu); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/MATERIAL NON-BLOCKING//g' "$d/$f"; done; record "NEG carriers lose the materiality classes" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bv); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Correction loops terminate\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the correction-loops heading" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bw); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/the round does not open//g' "$d/$f"; done; record "NEG carriers lose the round-opening gate" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bx); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/never regenerated or forced into semantic parity//g' "$d/$f"; done; record "NEG carriers lose the partition non-regeneration bound" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3by); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Executor preflight — read the finished object before handing it off\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the executor-preflight heading" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3bz); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*The parent verifies every internal finding\*\*//g' "$d/$f"; done; record "NEG carriers lose parent verification of internal findings" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3ca); perl -0pi -e 's/\*\*Proportionate verdicts\.\*\*//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses proportionate verdicts" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cb); perl -0pi -e 's/REVIEW-13/REVIEW-19/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the REVIEW-13 proportionate-verdicts row" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cc); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/internal-clean never replaces the external advisor//g' "$d/$f"; done; record "NEG carriers lose the internal-clean-is-not-approval bound" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cd); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/must demonstrate one real negative or control case//g' "$d/$f"; done; record "NEG carriers lose the checker-demonstration rule" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3ce); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Readiness receipt\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the readiness-receipt heading" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cf); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/re-anchor to the current live owner or baseline//g' "$d/$f"; done; record "NEG carriers lose the rework re-anchor threshold" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cg); perl -0pi -e 's/MATERIAL NON-BLOCKING//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the materiality classes" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3en); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Evidence localization and pointer economy\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the evidence-localization / pointer-economy rule" 1 "throughput-discipline" runlocal "$d"
d=$(owner_copy L3eo); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Artifact function sets the correction threshold\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the artifact-function correction threshold" 1 "throughput-discipline" runlocal "$d"
d=$(owner_copy L3ep); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*The declared review identity\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the declared-review-identity contract" 1 "throughput-discipline" runlocal "$d"
d=$(owner_copy L3eq); perl -0pi -e 's/\*\*Apply proportionality by artifact function\.\*\*//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses artifact-function proportionality" 1 "throughput-discipline" runlocal "$d"
d=$(owner_copy L3er); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/report the declared review identity as part of the readiness receipt/report its exact locator, baseline, byte size, and SHA-256 as part of the readiness receipt/g' "$d/$f"; done; record "NEG carriers reintroduce an unconditional review-identity recital" 1 "throughput-discipline" runlocal "$d"
d=$(owner_copy L3ch); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/name the credible failure mode and correct it before proceeding//g' "$d/$f"; done; record "NEG carriers lose the named-failure-mode blocking criterion" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3ci); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/reload the final bytes from disk and perform one end-to-end parent cold read of the deliverable and its surrounding frame//g' "$d/$f"; done; record "NEG carriers lose the parent cold-read obligation while the preflight heading remains" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cj); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/never the delta alone//g' "$d/$f"; done; record "NEG carriers lose the never-the-delta-alone bound" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3ck); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\Qparent semantic self-review: COMPLETE\E//g' "$d/$f"; done; record "NEG carriers lose the parent-self-review receipt field while the receipt heading remains" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cl); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\Qinternal adversarial preflight: PERFORMED | NOT TRIGGERED | UNAVAILABLE\E//g' "$d/$f"; done; record "NEG carriers lose the preflight-disposition receipt field while the receipt heading remains" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cm); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/does not reopen, append to, or generate a successor for the frozen object//g' "$d/$f"; done; record "NEG carriers lose the frozen-record no-reopen threshold" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3cn); perl -0pi -e 's/does not require the frozen object to be reopened//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the frozen-record threshold" 1 "throughput-discipline clause(s) missing" runlocal "$d"
d=$(owner_copy L3co); perl -0pi -e 's/does not reopen, append to, or generate a successor for a frozen object//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the frozen-record threshold" 1 "throughput-discipline clause(s) missing" runlocal "$d"
# L3cp..L3db guard the P2-2 TBI AMENDMENTS (check 11d): denial-scope (Private-Memory Write Gate) and
# retrieval-obligation (Required Reading). Two grains — headline anchors AND every operative sentence — one
# fixture per guarded loss; all non-heading fixtures prove obligation losses fail while headings survive.
d=$(owner_copy L3cp); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*Denial stops the mutation, not unrelated work\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the denial-scope heading" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cq); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/do not retry it through another tool or surface//g' "$d/$f"; done; record "NEG carriers lose the no-retry-through-another-surface bound while the denial heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cr); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Stop the broader task only when its completion actually depends on the prohibited mutation//g' "$d/$f"; done; record "NEG carriers lose the dependency-only stop condition while the denial heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cs); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*A named-but-unread governing source is a defect, not a caveat\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the named-but-unread heading" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3ct); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Retrieve it before producing the governed output//g' "$d/$f"; done; record "NEG carriers lose the retrieve-before-output obligation while its heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cu); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/\*\*A declared read order is not a cost-benefit input\.\*\*//g' "$d/$f"; done; record "NEG carriers lose the read-order heading" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cv); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Never silently substitute a live sufficiency judgment or close by proposing the required read as future work//g' "$d/$f"; done; record "NEG carriers lose the no-silent-substitution bound while the read-order heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cw); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/state that fact, the reason, and the resulting limit in the same turn//g' "$d/$f"; done; record "NEG carriers lose the unavailability-honesty bound while its heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cx); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/continue the unrelated task to the extent the task remains independently authorized and technically possible//g' "$d/$f"; done; record "NEG carriers lose the bounded continuation permission while the denial heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cy); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/state that dependency explicitly//g' "$d/$f"; done; record "NEG carriers lose the explicit-dependency bound while the denial heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3cz); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/every pre-flight coverage requirement and stop condition of this gate is unaffected//g' "$d/$f"; done; record "NEG carriers lose the coverage-stop preservation bound while the denial heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3da); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/If the active authority explicitly waives the read or the source is technically unavailable//g' "$d/$f"; done; record "NEG carriers lose the waiver antecedent while its guarded consequent remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
d=$(owner_copy L3db); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/Skip it only on explicit waiver or unavoidable unavailability//g' "$d/$f"; done; record "NEG carriers lose the sole exception bound while the read-order heading remains" 1 "denial-scope/retrieval-obligation clause(s) missing" runlocal "$d"
# L3dc..L3dv guard the P2-3 APERTURE + SOURCE-IDENTITY clauses (check 11e): the declared-ingress-aperture /
# relay-sufficiency amendment (shared + root) and the vendor-neutral mounted-source identity limb folded into
# registry READ-2, deployed to the advisor-bootstrap and generic index templates. One fixture per guarded
# loss per carrier class.
d=$(owner_copy L3dc); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/is sufficient for the scoped placement//g' "$d/$f"; done; record "NEG carriers lose the aperture-sufficiency headline fragment" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dd); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/the relay is the routing grant//g' "$d/$f"; done; record "NEG carriers lose the relay-is-the-routing-grant bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3de); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/asked to authorize the same route again//g' "$d/$f"; done; record "NEG carriers lose the no-re-authorization bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3df); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/including a separately operated one — may use the aperture//g' "$d/$f"; done; record "NEG carriers lose the any-ASK-operated-origin bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dg); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/need not become the byte courier//g' "$d/$f"; done; record "NEG carriers lose the no-byte-courier bound in the aperture clause" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dh); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/routing remains distinct from feeding, ingestion, disposition, and implementation authority//g' "$d/$f"; done; record "NEG carriers lose the routing-separation bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3di); perl -0pi -e 's/display\s+labels\s+are\s+inspection\s+metadata,\s+not\s+source\s+identity//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the source-identity headline" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dj); perl -0pi -e 's/establishes\s+neither\s+a\s+duplicate\s+local\s+file,\s+nor\s+multiple\s+standing\s+mounts,\s+nor\s+incorrect\s+mounted\s+bytes//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the non-authoritative-decoration bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dk); perl -0pi -e 's{standing-source\s+cardinality}{}gi' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the standing-source cardinality obligation" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dl); perl -0pi -e 's/possible\s+thread-context\s+staleness,\s+not\s+proof\s+that\s+the\s+current\s+upload\s+succeeded//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the bounded thread-staleness wording" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dm); perl -0pi -e 's/display\s+labels\s+are\s+inspection\s+metadata,\s+not\s+source\s+identity//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the source-identity headline" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dn); perl -0pi -e 's/establishes\s+neither\s+a\s+duplicate\s+local\s+file,\s+nor\s+multiple\s+standing\s+mounts,\s+nor\s+incorrect\s+mounted\s+bytes//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the non-authoritative-decoration bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3do); perl -0pi -e 's{standing-source\s+cardinality}{}gi' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the standing-source cardinality obligation" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dp); perl -0pi -e 's/possible\s+thread-context\s+staleness,\s+not\s+proof\s+that\s+the\s+current\s+upload\s+succeeded//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the bounded thread-staleness wording" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dq); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/the aperture confers nothing beyond the one exact create//g' "$d/$f"; done; record "NEG carriers lose the nothing-beyond-one-create bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dr); for f in protocol/AGENTS.shared.md AGENTS.md; do perl -0pi -e 's/material outside the declared payload class//g' "$d/$f"; done; record "NEG carriers lose the payload-class bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3ds); perl -0pi -e 's/exact\s+bytes\s+or\s+hashes\s+only\s+where\s+byte\s+identity\s+is\s+genuinely\s+load-bearing//g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the load-bearing-identity obligation" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dt); perl -0pi -e 's/exact\s+bytes\s+or\s+hashes\s+only\s+where\s+byte\s+identity\s+is\s+genuinely\s+load-bearing//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the load-bearing-identity obligation" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3du); perl -0pi -e 's/inspection metadata, not source identity//g' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses the source-identity form" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
d=$(owner_copy L3dv); perl -0pi -e 's/never\s+sufficient\s+for\s+cardinality,\s+expected\s+identity,\s+or\s+revision//g' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses the label supporting-only bound" 1 "aperture/source-identity clause(s) missing" runlocal "$d"
# L3dw..L3ea guard the R1 residual-precision corrections (check 11f): the template ARRO sentence's "authorized"
# qualifier, the OVL-ECO-2 per-hosted-Project topology (UO homes two hosted Projects), the registry's
# census-per-hosted-Project precision, and the state-agnostic PCS metadata in the core-ecology profile
# (current carrier/hold state lives only in the operator ledger). One fixture per guarded loss.
d=$(owner_copy L3dw); perl -0pi -e 's/retrievable through the authorized mapped route/retrievable through the mapped route/g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap drops the authorized qualifier from the mapped route" 1 "advisor-bootstrap:{authorized-mapped-route}" runlocal "$d"
d=$(owner_copy L3dx); perl -0pi -e 's/^(\| OVL-ECO-2 .*?)TMK-facing domain-authority review/${1}second review surface/m' "$d/docs/advisor-project-surface-architecture.md"; record "NEG OVL-ECO-2 loses the two-UO-hosted-Projects topology" 1 "architecture:{OVL-ECO-2 two-UO-hosted-Projects}" runlocal "$d"
# the registry is hard-wrapped: this sentence spans a line break in the raw bytes (the check flattens before
# matching), so the mutation must target \s+ or it silently no-ops and reports a false PASS-shaped rc=0.
d=$(owner_copy L3dy); perl -0pi -e 's/Census each\s+hosted Project, not each repo/Census each repo/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the census-per-hosted-Project precision" 1 "architecture:{census-per-hosted-Project}" runlocal "$d"
d=$(owner_copy L3dz); perl -0pi -e 's/applicable to this profile\./applicable to this profile, no carrier yet./ or die' "$d/protocol/profiles/core-ecology.md"; record "NEG core-ecology metadata regains a current PCS carrier-state claim" 1 "core-ecology:{current PCS carrier-state claim" runlocal "$d"
d=$(owner_copy L3ea); perl -0pi -e 's/live only in the operator protocol-consumer ledger/live in this profile/g' "$d/protocol/profiles/core-ecology.md"; record "NEG core-ecology metadata loses the ledger-owns-PCS-state pointer" 1 "core-ecology:{ledger-owns-PCS-state pointer}" runlocal "$d"
d=$(owner_copy L3eb); perl -0pi -e 's/retrievable through the authorized mapped route/retrievable through the mapped route/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry acceptance prose drops the authorized qualifier" 1 "architecture:{authorized-mapped-route}" runlocal "$d"
d=$(owner_copy L3ec); perl -0pi -e 's/retrievable through the authorized mapped route/retrievable through the mapped route/g' "$d/docs/project-instantiation-workflow.md"; record "NEG instantiation workflow drops the authorized qualifier" 1 "instantiation:{authorized-mapped-route}" runlocal "$d"
d=$(owner_copy L3ed); perl -0pi -e 's/personal-context-system applicability is declared here/personal-context-system = applicable-no-carrier/ or die' "$d/protocol/manifest.json"; record "NEG manifest note regains the applicable-no-carrier state label" 1 "manifest:{applicable-no-carrier label" runlocal "$d"
# the ledger phrase now legitimately occurs TWICE in the manifest (state-agnostic note + truthful amended_by
# provenance), and amended_by precedes note in the rule object — so this mutation anchors on the note-unique
# prefix "declared here; its current" (provenance reads "remains declared here while current") to strip the
# NOTE's phrase specifically. The check is note-scoped via jq, so only the note's loss may trip it.
d=$(owner_copy L3ee); perl -0pi -e 's/declared here; its current carrier\/hold\/visibility\/propagation state lives only in the operator protocol-consumer ledger/declared here; its state lives in this manifest/ or die' "$d/protocol/manifest.json"; record "NEG manifest note loses the ledger-owns-PCS-state pointer" 1 "manifest:{ledger-owns-PCS-state pointer}" runlocal "$d"
# POS: truthful amended_by provenance MAY name the retired historical label while the current note stays
# state-agnostic — the note-scoped check must not misread historical provenance as a current state claim.
d=$(owner_copy L3eh); python3 -c "
import json, io, sys
p = '$d/protocol/manifest.json'
m = json.load(open(p))
rs = [r for r in m['rules'] if r.get('rule_id') == 'inbound-tbi-ecology-intake']
assert len(rs) == 1
rs[0]['amended_by'].append('#999 / 0000000000000000000000000000000000000000 (historical fixture entry: names the retired applicable-no-carrier label in provenance only)')
json.dump(m, io.open(p, 'w', encoding='utf-8'), indent=1, ensure_ascii=False)
"; record "POS amended_by provenance names the retired label while the note stays state-agnostic" 0 "ALL CHECKS PASSED" runlocal "$d"
# NEG: the note lookup fails closed — a renamed rule_id yields zero matches and must FAIL, never fall
# through to a vacuous pass of the note-content assertions.
d=$(owner_copy L3ei); perl -0pi -e 's/"rule_id": "inbound-tbi-ecology-intake"/"rule_id": "inbound-tbi-ecology-intake-renamed"/ or die' "$d/protocol/manifest.json"; record "NEG note lookup fails closed on a missing rule match" 1 "note lookup FAILED (fail-closed)" runlocal "$d"
# the subtle umbrella-category error: the row keeps its two-Project inventory (TMK-facing text intact)
# but re-collapses the role-neutral "hosted Projects" umbrella into "hosted advisor Projects" — which
# misclassifies UO-TMK (a hosted domain-authority Project, not an advisor Project).
d=$(owner_copy L3ef); perl -0pi -e 's/^(\| OVL-ECO-2 .*?)hosted Projects\*\*/${1}hosted advisor Projects**/m or die' "$d/docs/advisor-project-surface-architecture.md"; record "NEG OVL-ECO-2 re-collapses the umbrella to advisor-role while keeping the TMK-facing inventory" 1 "architecture:{OVL-ECO-2 collapsed advisor-role umbrella" runlocal "$d"
# isolate the NEGATIVE guard: keep the role-neutral umbrella intact and reintroduce the advisor-role
# collapse elsewhere in the row — only the forbidden-phrase assertion can catch this. RETARGETED at FSE-2A:
# the R5 rewrite of OVL-ECO-2 removed the hard-coded "homes two hosted Projects" topology clause this
# mutation used to anchor on, so it anchors on the enumeration obligation instead. Same isolating intent,
# same single assertion armed; the umbrella, the TMK-facing literal, and the per-hosted-Project literal
# all survive the mutation, so only check.sh's forbidden-phrase guard can produce the diagnostic.
d=$(owner_copy L3eg); perl -0pi -e 's/^(\| OVL-ECO-2 .*?)every active downstream hosted Project by surface/${1}every active downstream hosted advisor Projects by surface/m or die' "$d/docs/advisor-project-surface-architecture.md"; record "NEG OVL-ECO-2 topology clause re-collapses to advisor-role while the umbrella stays role-neutral" 1 "architecture:{OVL-ECO-2 collapsed advisor-role umbrella" runlocal "$d"
d=$(owner_copy L3ba); perl -0pi -e 's/\*\*Truth preservation and contractual locators\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the truth-preservation carve-out" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3bb); perl -0pi -e 's/terminal outstanding-feed-obligation overlay/unconsumed feed-queue marker/g' "$d/$PROCEDURE_REL"; record "NEG outgoing unconsumed-feed-queue framing reintroduced" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# the bootstrap template is hard-wrapped, so this sentence spans a line break in the RAW file even though the
# check flattens before matching. The mutation must target the real bytes (\s+), or it silently no-ops and the
# fixture reports a false PASS-shaped rc=0 against an unmutated tree.
d=$(owner_copy L3bc); perl -0pi -e 's/a -PTX may carry the\s+terminal -TBI overlay/a -PTX never carries the terminal -TBI overlay/g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses PTX overlay eligibility" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# L3bd..L3bh guard the three overlay-resolution mechanics the landed method owner carries: WHOSE read satisfies
# the obligation, the bounded already-read recovery, and the non-feed cancellation exit. Each is separately
# droppable from a carrier that states the branch table correctly, which is exactly why each needs its own guard.
d=$(owner_copy L3bd); perl -0pi -e 's/A source-side inspection — reading a governing record, verifying bytes, or consulting an inspection copy — does not satisfy it/A source-side inspection also satisfies it/g' "$d/$PROCEDURE_REL"; record "NEG source-side inspection falsely satisfies the feed obligation" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3be); perl -0pi -e 's/Record the successful read and the unresolved-role\/state exception//g' "$d/$PROCEDURE_REL"; record "NEG already-read ambiguity resolved without an exception record" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3bf); perl -0pi -e 's/treat \*\*terminal `-TBI` alone\*\* as temporarily non-authoritative feed-obligation evidence/treat the filename as temporarily non-authoritative queue evidence/g' "$d/$PROCEDURE_REL"; record "NEG whole filename demoted instead of terminal -TBI alone" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3bg); perl -0pi -e 's/it is \*\*not\*\* ingestion, \*\*not\*\* a disposition, and \*\*not\*\* a `decline`/it is a decline/g' "$d/$PROCEDURE_REL"; record "NEG cancellation misread as ingestion or decline" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3bh); perl -0pi -e 's/\*\*A fresh routed handoff may never become bare and unmarked this way\*\*//g' "$d/$PROCEDURE_REL"; record "NEG fresh handoff may silently become bare through cancellation" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# L3bi..L3bk guard the three Stage-2 clusters. L3bi is the important one: the advisor-architecture REGISTRY is
# the semantic source the bootstrap is generated from, so a withdrawn rule surviving there can be reintroduced
# at the next regeneration even while every generated carrier is correct. A token-presence check cannot catch
# that — the earlier suite verified `LIFE-5c` existed, not what the row said, and the prohibition survived.
d=$(owner_copy L3bi); perl -0pi -e 's/the PTX artifact itself \*\*may carry terminal `-TBI`\*\*.*?project truth\./do not stack `-PTX` with `-TBI`./s' "$d/docs/advisor-project-surface-architecture.md"; record "NEG advisor registry reintroduces the PTX no-stacking prohibition" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The two-axis evidence model: terminal -TBI is NOT disposition evidence and is excluded from the agreement check.
d=$(owner_copy L3bj); perl -0pi -e 's/UNDERLYING DURABLE-STATE MARKER, never with terminal -TBI/filename marker, including terminal -TBI/g' "$d/$PROCEDURE_REL"; record "NEG two-axis filename evidence re-collapsed into one" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The state machine must stay scoped to the fresh-awaiting-first-ingestion state, not all -TBI artifacts.
d=$(owner_copy L3bk); perl -0pi -e 's/\*\*State machine — scoped to the fresh-handoff state\.\*\* For a \*\*fresh routed handoff awaiting first ingestion\*\*:/**State machine.**/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry state machine broadened to every -TBI artifact" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# L3bl guards the DISTRIBUTABLE core-ecology profile. The mutation is applied to BOTH the owner profile and the
# resolved root block so owner/root byte parity still holds -- parity proves the two agree, not that they are
# right, so this fixture proves the new SEMANTIC assertion is what rejects the defect, not the parity check.
d=$(owner_copy L3bl); for f in protocol/profiles/core-ecology.md AGENTS.md; do perl -0pi -e 's/The \*\*handoff-marker use\*\* of `-TBI` applies to material crossing between separately-operated or walled surfaces\. The orthogonal terminal overlay may also be applied to an eligible same-surface artifact or addressed copy under the preceding rule\./`-TBI` applies to material crossing between separately-operated or walled surfaces./g' "$d/$f"; done; record "NEG core-ecology profile reverts to cross-surface-only -TBI (owner+root, parity preserved)" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
# The ingestion-evidence boundary: content read IS ingestion. A carrier that inserts a step between them
# reintroduces the "fed but somehow not ingested after reading it" gap the four-event model closed.
d=$(owner_copy L3au); perl -0pi -e 's/Successful content read into active context \*is\* ingestion/Fetched \x{2260} read into context \x{2260} ingested/g' "$d/templates/_INDEX-project.template.md"; record "NEG index template breaks content-read = ingestion" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3av); perl -0pi -e 's/no routed artifact ingested unless its exact filename is an exception//g' "$d/templates/_INDEX-project.template.md"; record "NEG index template loses operative FROZEN semantics" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L4); perl -0pi -e "s/(BEGIN profile-body: architecture-uncertain -->)/\$1\nINJECT/" "$d/protocol/profiles/architecture-uncertain.md"; record "NEG profile/overlay drift" 1 "architecture-uncertain profile/overlay drift" runlocal "$d"
d=$(owner_copy L5); perl -0pi -e "s/<!-- PROFILE BLOCKS ARE INSERTED HERE BY THE PROPAGATION WAVE -->/<!-- BEGIN profile: core-ecology -->/" "$d/templates/AGENTS.template.md"; record "NEG template carries installed-looking profile" 1 "installed-looking profile marker" runlocal "$d"
d=$(owner_copy L6); perl -0pi -e "s/\\A/X\n/" "$d/protocol/fragments/standing-upstream-conformance-grant.md"; record "NEG grant fragment not body-only" 1 "fragment not body-only" runlocal "$d"
d=$(owner_copy L7); python3 - "$d/protocol/manifest.json" <<'PY'
import json,sys; m=json.load(open(sys.argv[1]))
# point a held rule at a hold that is NOT declared (leave the real hold intact) -> referential break
[r for r in m["rules"] if r["rule_id"]=="verification-method-bundle"][0]["active_holds"]=["hold-nonexistent-xyz"]
json.dump(m,open(sys.argv[1],"w"),indent=1)
PY
record "NEG manifest hold referential break" 1 "undeclared holds referenced" runlocal "$d"
d=$(owner_copy L8); python3 - "$d/protocol/manifest.json" <<'PY'
import json,sys; m=json.load(open(sys.argv[1]))
# a still-candidate rule (independent of which candidate activates in the owner PR)
[r for r in m["rules"] if r["rule_id"]=="memory-reconciliation-follows-durable-landing"][0]["activated_by"]="#999 / deadbeef"
json.dump(m,open(sys.argv[1],"w"),indent=1)
PY
record "NEG candidate given activation provenance" 1 "manifest fails manifest.schema.json" runlocal "$d"
d=$(owner_copy L9); python3 - "$d/protocol/manifest.json" <<'PY'
import json,sys; m=json.load(open(sys.argv[1]))
m["rules"][0]["scope_class"]="bogus-class"
json.dump(m,open(sys.argv[1],"w"),indent=1)
PY
record "NEG manifest schema violation (bad enum)" 1 "manifest fails manifest.schema.json" runlocal "$d"

# ---- WAVE / ALL NEGATIVES (build/mutate a consumer, run a one-consumer map) ----
one_wave_map pipeline separately-operated | jq '.consumers.pipeline.ref = "no-such-ref"' > "$WORK/m.json"
record "NEG --wave unresolvable ref" 1 "ref 'no-such-ref' not found" runmode --wave "$WORK/m.json"
jq 'del(.consumers["personal-context-system"])' "$WORK/map-all.json" > "$WORK/m2.json"
record "NEG --all applicable consumer absent from map" 1 "personal-context-system absent from map" runmode --all "$WORK/m2.json"

# consumer mutation negatives — build fresh, mutate, run one-consumer --wave
mkwave(){ one_wave_map "$1" "$2" > "$WORK/w.json"; runmode --wave "$WORK/w.json"; }

# The same fetched ref must contain both carriers. A local worktree copy cannot
# make up for missing/deformed content in that ref.
for kind in missing stale symlink; do
  build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"
  d="$WORK/consumers/method-ASK"
  case "$kind" in
    missing) rm "$d/$PROCEDURE_REL" ;;
    stale) printf '\n' >> "$d/$PROCEDURE_REL" ;;
    symlink) rm "$d/$PROCEDURE_REL"; ln -s "$OWNER/$PROCEDURE_REL" "$d/$PROCEDURE_REL" ;;
  esac
  ( cd "$d" && git add -A && git commit -qm "fixture: $kind procedure" && git push -q origin main )
  record "NEG $kind procedure at new pin" 1 "missing or mismatched procedure at shared-block pin" mkwave method-ASK direct-core
done

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/(<!-- BEGIN shared: AGENTS.shared.md -->)/$1\nDRIFT/'
record "NEG consumer shared-block drift" 1 "shared block missing/DRIFT" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/(<!-- BEGIN profile: core-ecology -->)/$1\nOWNER-EXPLANATION-WRAPPER/'
record "NEG consumer profile owner-wrapper/drift" 1 "profile core-ecology drift or owner-wrapper inserted" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "not-a-40hex-pin"
record "NEG malformed owner pin" 1 "not a 40-hex owner commit" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "0000000000000000000000000000000000000000"
record "NEG 40hex pin not a commit in owner repo" 1 "not a commit in the owner repo" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/PROFILES: \[core-ecology\]/PROFILES: []/'
record "NEG metadata PROFILES vs installed mismatch" 1 "installed profiles" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/(<!-- END profile: core-ecology -->)/$1\n<!-- BEGIN profile: core-ecology -->\n<!-- END profile: core-ecology -->/'
record "NEG duplicate installed profile" 1 "duplicate installed profile" mkwave method-ASK direct-core

build_consumer pipeline - y separately-operated "$OWNER_PIN"; mutate_consumer pipeline 's/standing write jurisdiction/standing write CHANGED/'
record "NEG installed grant changed" 1 "grant DRIFT vs fragment" mkwave pipeline separately-operated

build_consumer pipeline - y separately-operated "$OWNER_PIN"; mutate_consumer pipeline 's/<!-- BEGIN grant.*?<!-- END grant -->//s'
record "NEG GRANT_FRAGMENT declared but body absent" 1 "declares grant but none installed" mkwave pipeline separately-operated

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/<!-- BEGIN local-delta -->//'
record "NEG consumer local-delta markers removed" 1 "local-delta markers not exactly once" mkwave method-ASK direct-core

build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"
one_wave_map method-ASK separately-operated > "$WORK/w.json"   # map says separately-operated; metadata says direct-core
record "NEG operating-surface map contradicts metadata" 1 "!= map" runmode --wave "$WORK/w.json"

build_consumer method-ASK core-ecology n direct-core "self-resolving-owner-root"
record "NEG self-resolving pin on non-owner consumer" 1 "not the protocol owner" mkwave method-ASK direct-core

# ---- Stage-2 exact-head additions (B1/B2/B4/B5) ----
# B2: root local-delta markers removed (--local)
d=$(owner_copy B2root); perl -0pi -e 's/<!-- BEGIN local-delta -->//' "$d/AGENTS.md"; record "NEG root local-delta markers removed" 1 "root local-delta markers not exactly once" runlocal "$d"
# B1: git fetch failure with a stale local ref (origin deleted, origin/main still cached)
build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; rm -rf "$WORK/consumers/method-ASK.git"
record "NEG git fetch failure (stale local ref)" 1 "git fetch failed" mkwave method-ASK direct-core
# B4: carrier-metadata fixed fields + grant id/pin + byte identity
build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's/CARRIER_TYPE: resolved-local/CARRIER_TYPE: bogus-type/'
record "NEG wrong CARRIER_TYPE" 1 "CARRIER_TYPE" mkwave method-ASK direct-core
build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"; mutate_consumer method-ASK 's{SHARED_BLOCK_SOURCE: apexSolarKiss/control-surface/protocol/AGENTS.shared.md}{SHARED_BLOCK_SOURCE: evil/other/AGENTS.shared.md}'
record "NEG wrong SHARED_BLOCK_SOURCE" 1 "SHARED_BLOCK_SOURCE" mkwave method-ASK direct-core
build_consumer pipeline - y separately-operated "$OWNER_PIN"; mutate_consumer pipeline 's/GRANT_FRAGMENT: standing-upstream-conformance-grant@/GRANT_FRAGMENT: wrong-grant-id@/'
record "NEG wrong grant fragment id" 1 "GRANT_FRAGMENT id" mkwave pipeline separately-operated
build_consumer pipeline - y separately-operated "$OWNER_PIN"; mutate_consumer pipeline 's/(GRANT_FRAGMENT: standing-upstream-conformance-grant@).*/${1}0000000000000000000000000000000000000000/'
record "NEG grant pin != SHARED_BLOCK_PIN" 1 "GRANT_FRAGMENT pin" mkwave pipeline separately-operated
build_consumer pipeline - y separately-operated "$OWNER_PIN"; mutate_consumer pipeline 's/(<!-- BEGIN grant: standing-upstream-conformance-grant -->\n)/${1}\n/'
record "NEG grant blank-line drift (byte identity enforced)" 1 "grant DRIFT vs fragment" mkwave pipeline separately-operated
# B5: profile applicability + exclusion + required-completeness + multi-profile parsing
build_consumer pipeline core-ecology y separately-operated "$OWNER_PIN"
record "NEG AP adopts excluded core-ecology" 1 "explicit_exclusions" mkwave pipeline separately-operated
build_consumer method-ASK - n direct-core "$OWNER_PIN"
record "NEG direct-core omits required core-ecology" 1 "missing required profile core-ecology" mkwave method-ASK direct-core
build_consumer method-ASK architecture-uncertain n direct-core "$OWNER_PIN"
record "NEG opt-in-only omits required core-ecology" 1 "missing required profile core-ecology" mkwave method-ASK direct-core
build_consumer method-ASK core-ecology n direct-core "$OWNER_PIN"
record "POS direct-core installs required core-ecology" 0 "ALL CHECKS PASSED" mkwave method-ASK direct-core
build_consumer method-ASK "core-ecology architecture-uncertain" n direct-core "$OWNER_PIN"
record "POS multi-profile: core-ecology + architecture-uncertain" 0 "ALL CHECKS PASSED" mkwave method-ASK direct-core
# B5b: a SEPARATELY-OPERATED consumer bound by a profile. advisor-project-surface is the first profile whose
# applies_to crosses the direct-core boundary, so required-completeness had never been exercised for AP/UO.
build_consumer pipeline - y separately-operated "$OWNER_PIN"
record "NEG separately-operated omits required advisor-project-surface" 1 "missing required profile advisor-project-surface" mkwave pipeline separately-operated
build_consumer pipeline advisor-project-surface y separately-operated "$OWNER_PIN"
record "POS separately-operated carries advisor-project-surface" 0 "ALL CHECKS PASSED" mkwave pipeline separately-operated
# B5c: the same requirement on urban-observatory, where the negative installs only an opt-in profile.
# architecture-uncertain's applies_to is EMPTY, so it is opt-in and satisfies no requirement.
# Same idiom as "NEG opt-in-only omits required core-ecology" — installing SOME profile is not installing THE one.
build_consumer urban-observatory architecture-uncertain y separately-operated "$OWNER_PIN"
record "NEG UO opt-in-only omits required advisor-project-surface" 1 "missing required profile advisor-project-surface" mkwave urban-observatory separately-operated
build_consumer urban-observatory "architecture-uncertain advisor-project-surface" y separately-operated "$OWNER_PIN"
record "POS UO carries architecture-uncertain + advisor-project-surface" 0 "ALL CHECKS PASSED" mkwave urban-observatory separately-operated

# ---- HOST-1 // hosted-Project configuration (PROJECT-CONFIG home + A13 timing branches) ----
# One negative per INDEPENDENT failure mode, not per synonym. Wrap-prone clauses use \s+ anchors:
# a literal-space anchor silently no-ops on a line-wrapped phrase, which makes the fixture inert and
# the coverage claim false. Three fixtures were caught inert that way while preparing this set.
record "POS HOST-1 per-instance + PROJECT-CONFIG + A13 branches" 0 "ALL CHECKS PASSED" runlocal "$OWNER"
d=$(owner_copy Ha); perl -0pi -e 's/\| HOST-1 \|/| HOST-9 |/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the HOST-1 row" 1 "HOST-1-registry-row" runlocal "$d"
d=$(owner_copy Hb); perl -0pi -e 's/\*\*PROJECT-CONFIG\*\*/**PC**/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG placement contract loses PROJECT-CONFIG" 1 "PROJECT-CONFIG-placement-home" runlocal "$d"
d=$(owner_copy Hc); perl -0pi -e 's/A13\s+each\s+exact\s+hosted\s+Project\s+INSTANCE/A13 the hosted Project role/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A13 stops being keyed to the Project instance" 1 "A13-instance-keyed" runlocal "$d"
d=$(owner_copy Hd); perl -0pi -e 's/The\s+Project\s+instance\s+is\s+the\s+configuration\s+unit/The hosted Project role is the configuration unit/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG config unit regresses from instance to role" 1 "instance-is-the-unit" runlocal "$d"
d=$(owner_copy He); perl -0pi -e 's/A\s+role-keyed\s+record\s+would\s+flatten\s+exactly/Role keying is adequate for/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG role-keying hazard rationale lost" 1 "role-keying-hazard" runlocal "$d"
d=$(owner_copy Hf); perl -0pi -e 's/this\s+requirement\s+creates\s+no\s+cross-wall\s+ownership\s+or\s+conformance\s+claim/it governs those Projects too/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG personal-context cross-wall boundary lost" 1 "personal-context-scope-boundary" runlocal "$d"
d=$(owner_copy Hg); perl -0pi -e 's/Memory\s+scope\s+is\s+a\s+function-specific\s+decision,\s+not\s+a\s+universal\s+setting\./Memory scope is always Project-only./gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG function-specific rule collapses to universal" 1 "function-specific-not-universal" runlocal "$d"
d=$(owner_copy Hh); perl -0pi -e 's/may\s+choose\s+the\s+host.s\s+default\s+scope/must choose Project-only/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG Default no longer permitted for continuity" 1 "Default-permitted" runlocal "$d"
d=$(owner_copy Hi); perl -0pi -e 's/not\s+a\s+default\s+to\s+apply\s+everywhere/the correct default everywhere/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG universal Project-only mandate reintroduced" 1 "no-universal-Project-only" runlocal "$d"
d=$(owner_copy Hj); perl -0pi -e 's/Project-only\s+alone\s+does\s+not\s+make\s+a\s+new\s+thread\s+fresh/Project-only makes a new thread fresh/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG clean-room clause lost (scope alone claimed sufficient)" 1 "clean-room-additional-to-scope" runlocal "$d"
d=$(owner_copy Hk); perl -0pi -e 's/empty-Project workflow/workflow/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG empty-Project workflow requirement lost" 1 "empty-Project-workflow" runlocal "$d"
d=$(owner_copy Hl); perl -0pi -e 's/NEW PROJECT INSTANCE/ANY INSTANCE/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG new-instance timing branch lost" 1 "new-instance-branch" runlocal "$d"
d=$(owner_copy Hm); perl -0pi -e 's/decision\s+timing\s+=\s+pre-creation/decision timing = pre-activation/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG pre-creation timing weakened" 1 "pre-creation-timing" runlocal "$d"
d=$(owner_copy Hn); perl -0pi -e 's/must\s+NOT\s+assert\s+or\s+imply\s+that\s+a\s+creation-time\s+decision\s+occurred/may be described as a creation-time decision/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG retroactive creation-time claim permitted" 1 "no-retroactive-creation-claim" runlocal "$d"
d=$(owner_copy Ho); perl -0pi -e 's/Dropbox connector access/Storage access/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG Library / Dropbox distinction collapsed" 1 "Dropbox-distinguished" runlocal "$d"
d=$(owner_copy Hp); perl -0pi -e 's/authorizes\s+no\s+Project\s+recreation\s+and\s+no\s+settings\s+change/requires Project recreation/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG no-rebuild boundary lost" 1 "no-rebuild-authorized" runlocal "$d"
d=$(owner_copy Hq); perl -0pi -e 's/recorded as intentional/normalized/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG existing deviations normalized rather than recorded" 1 "no-normalization" runlocal "$d"
d=$(owner_copy Hr); perl -0pi -e 's/possible\s+but\s+disruptive\s+and\s+may\s+require/possible but disruptive and requires/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG bounded migration becomes mandatory thread loss" 1 "bounded-migration-form" runlocal "$d"
d=$(owner_copy Hs); printf '\nThreads must be moved or abandoned.\n' >> "$d/docs/advisor-project-surface-architecture.md"; record "NEG INJECT mandatory thread-movement wording" 1 "STALE mandatory-thread-movement" runlocal "$d"
d=$(owner_copy Ht); printf '\nRecreation is technically impossible.\n' >> "$d/docs/advisor-project-surface-architecture.md"; record "NEG INJECT recreation-is-impossible overstatement" 1 "STALE recreation-impossible" runlocal "$d"
d=$(owner_copy Hu); printf '\nMemory scope grants Dropbox personal-root access.\n' >> "$d/docs/advisor-project-surface-architecture.md"; record "NEG INJECT memory-scope-grants-storage-access" 1 "STALE memory-grants-storage-access" runlocal "$d"
d=$(owner_copy Hv); perl -0pi -e 's/## Project configuration record/## Notes/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the config-record section" 1 "config-record-section" runlocal "$d"
d=$(owner_copy Hw); perl -0pi -e 's/hosted Project      \[exact Project name\]/hosted Project/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the exact-Project identity field" 1 "instance-identity-field" runlocal "$d"
d=$(owner_copy Hx); perl -0pi -e 's/role \/ function     \[continuity/role x [continuity/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the role/function field" 1 "role-function-field" runlocal "$d"
d=$(owner_copy Hy); perl -0pi -e 's/memory scope        \[Default \| Project-only\]/memory scope/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the memory-scope field" 1 "scope-field" runlocal "$d"
d=$(owner_copy Hz); perl -0pi -e 's/decision timing     \[pre-creation \| post-creation reconciliation\]/decision timing/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the decision-timing field" 1 "decision-timing-field" runlocal "$d"
d=$(owner_copy H1a); perl -0pi -e 's/review trigger      \[role change/review trigger [x/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the review-trigger field" 1 "review-trigger-field" runlocal "$d"
d=$(owner_copy H1b); perl -0pi -e 's/Repeat\s+this\s+block\s+once\s+per\s+exact\s+hosted\s+Project\s+instance/Fill in/gs' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the repeat-per-instance rule" 1 "repeatable-per-instance" runlocal "$d"
d=$(owner_copy H1c); perl -0pi -e 's/Claim repo state only from a named-file fetch/memory scope Default. Claim repo state only from a named-file fetch/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG INJECT config record INTO the paste fence" 1 "INSIDE the paste fence" runlocal "$d"
d=$(owner_copy H1d); printf '\nHOST-1 applies here.\n' >> "$d/protocol/AGENTS.shared.md"; record "NEG INJECT HOST-1 into the shared body" 1 "leaked into a distributable carrier" runlocal "$d"
d=$(owner_copy H1e); printf '\nHOST-1 applies here.\n' >> "$d/protocol/manifest.json"; record "NEG INJECT HOST-1 into the manifest" 1 "leaked into a distributable carrier" runlocal "$d"
d=$(owner_copy H1f); printf '\nHOST-1 applies here.\n' >> "$d/protocol/profiles/advisor-project-surface.md"; record "NEG INJECT HOST-1 into the profile" 1 "leaked into a distributable carrier" runlocal "$d"
d=$(owner_copy H1g); printf '\nHOST-1 applies here.\n' >> "$d/templates/advisor-project-bootstrap.template.md"; record "NEG INJECT HOST-1 into the bootstrap template" 1 "leaked into a distributable carrier" runlocal "$d"
d=$(owner_copy H1h); printf '\nHOST-1 applies here.\n' >> "$d/templates/_INDEX-project.template.md"; record "NEG INJECT HOST-1 into the index template" 1 "leaked into a distributable carrier" runlocal "$d"

# ---- HOST-1 // governed hosted-Project POPULATION (both creation paths + per-variant PROJECT-CONFIG carrier) ----
# The failure this set exists to catch: HOST-1 claims every instance using this deployment shape, while a
# creation path triggers only on "advisor surface" — so a hosted domain-authority review Project is created
# with an unexamined memory default the registry says is mandatory. Creation-path limbs are matched against
# the EXTRACTED memory-scope step, so a whole-line deletion must also fail closed (H2g, H2l).
d=$(owner_copy H2a); perl -0pi -e 's/hosted domain-authority review Project/hosted review Project/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG domain-authority variant leaves the population" 1 "domain-authority-variant-in-governed-population" runlocal "$d"
d=$(owner_copy H2b); perl -0pi -e 's/ASK-facing\s+repo-advisor\s+and\s+hosted\s+domain-authority\s+review\s+alike/every governed instance/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A13 stops naming both hosted variants" 1 "A13-population" runlocal "$d"
d=$(owner_copy H2c); perl -0pi -e 's/is\s+a\s+semantic\s+deployment\s+home,\s+not\s+one\s+named\s+file/is one named file/gs' "$d/docs/advisor-project-surface-architecture.md"; record "NEG PROJECT-CONFIG collapses to one named file" 1 "PROJECT-CONFIG-semantic-not-one-file" runlocal "$d"
d=$(owner_copy H2d); perl -0pi -e 's/own operator configuration canonical/own record/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG owner loses the per-variant carrier" 1 "arch:{per-variant-carrier}" runlocal "$d"
d=$(owner_copy H2e); perl -0pi -e 's/repo-advisor implementation of/carrier for/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template claimed as the universal carrier" 1 "repo-advisor-implementation-not-universal" runlocal "$d"
d=$(owner_copy H2f); perl -0pi -e 's/own operator configuration canonical/own record/g' "$d/templates/advisor-project-instructions.template.md"; record "NEG PI template loses the other-variant carrier" 1 "PI-template:{other-variant-carrier}" runlocal "$d"
d=$(owner_copy H2g); perl -0pi -e 's/^.*memory scope before the Project is created.*$//m' "$d/docs/project-instantiation-workflow.md"; record "NEG workflow drops the memory-scope step entirely" 1 "workflow:{memory-scope-step-absent}" runlocal "$d"
d=$(owner_copy H2h); perl -0pi -e 's/ASK-facing repo-advisor Project or a hosted/ASK-facing advisory surface or a hosted/g' "$d/docs/project-instantiation-workflow.md"; record "NEG workflow stops naming the repo-advisor variant" 1 "workflow:{repo-advisor-variant-named}" runlocal "$d"
d=$(owner_copy H2i); perl -0pi -e 's/hosted domain-authority review Project alike/hosted review surface alike/g' "$d/docs/project-instantiation-workflow.md"; record "NEG workflow stops naming the domain-authority variant" 1 "workflow:{domain-authority-variant-named}" runlocal "$d"
d=$(owner_copy H2j); perl -0pi -e 's/Personal-context Projects are separately governed/Those Projects are separately governed/g' "$d/docs/project-instantiation-workflow.md"; record "NEG workflow loses the personal-context boundary" 1 "workflow:{personal-context-boundary}" runlocal "$d"
d=$(owner_copy H2k); perl -0pi -e 's/if \*\*any hosted Project surface governed by/if an external advisor surface is planned, and \*\*any hosted Project surface governed by/g' "$d/docs/project-instantiation-workflow.md"; record "NEG workflow trigger narrowed back to advisor-only" 1 "workflow:{STALE advisor-only trigger}" runlocal "$d"
d=$(owner_copy H2l); perl -0pi -e 's/^.*memory-scope decision and its rationale.*$//m' "$d/prompts/project-instantiation-initial-prompt.md"; record "NEG prompt drops the memory-scope output entirely" 1 "prompt:{memory-scope-output-absent}" runlocal "$d"
d=$(owner_copy H2m); perl -0pi -e 's/ASK-facing repo-advisor Project or a hosted/ASK-facing advisory surface or a hosted/g' "$d/prompts/project-instantiation-initial-prompt.md"; record "NEG prompt stops naming the repo-advisor variant" 1 "prompt:{repo-advisor-variant-named}" runlocal "$d"
d=$(owner_copy H2n); perl -0pi -e 's/hosted domain-authority review Project\*\*/hosted review surface**/g' "$d/prompts/project-instantiation-initial-prompt.md"; record "NEG prompt stops naming the domain-authority variant" 1 "prompt:{domain-authority-variant-named}" runlocal "$d"
d=$(owner_copy H2o); perl -0pi -e 's/Personal-context Projects are separately governed/Those Projects are separately governed/g' "$d/prompts/project-instantiation-initial-prompt.md"; record "NEG prompt loses the personal-context boundary" 1 "prompt:{personal-context-boundary}" runlocal "$d"
d=$(owner_copy H2p); perl -0pi -e 's/- if any hosted Project surface governed by/- if an advisor surface is planned, and any hosted Project surface governed by/g' "$d/prompts/project-instantiation-initial-prompt.md"; record "NEG prompt trigger narrowed back to advisor-only" 1 "prompt:{STALE advisor-only trigger}" runlocal "$d"
d=$(owner_copy H2q); printf '\nThis template is the sole PROJECT-CONFIG carrier.\n' >> "$d/templates/advisor-project-instructions.template.md"; record "NEG INJECT sole-PROJECT-CONFIG-carrier into PI template" 1 "STALE sole-PROJECT-CONFIG-carrier claim" runlocal "$d"
d=$(owner_copy H2r); printf '\nThis template is the sole PROJECT-CONFIG carrier.\n' >> "$d/docs/advisor-project-surface-architecture.md"; record "NEG INJECT sole-PROJECT-CONFIG-carrier into owner text" 1 "STALE sole-PROJECT-CONFIG-carrier claim" runlocal "$d"
d=$(owner_copy H2s); printf '\nThis requirement includes personal-context Projects.\n' >> "$d/docs/advisor-project-surface-architecture.md"; record "NEG INJECT personal-context into the owner population" 1 "STALE personal-context pulled into the population" runlocal "$d"
d=$(owner_copy H2t); printf '\nThis requirement includes personal-context Projects.\n' >> "$d/docs/project-instantiation-workflow.md"; record "NEG INJECT personal-context into the workflow population" 1 "STALE personal-context pulled into the population" runlocal "$d"

# ---- HOST-1 // coverage accounting on BOTH axes ----
# Each fixture reverts ONE accounting axis to its pre-HOST-1 state — the exact defect a Stage-1 review caught
# in the v3 object, where the registry gained a 79th shared requirement while the ruling and deployed-presence
# axes still classified 78. Both fail on recomputed ARITHMETIC, not on a missing token, so a future edit that
# renames a category but stops balancing is still rejected.
d=$(owner_copy H3a); perl -0pi -e 's/^  NEW +2 .*\n.*\n +own revision rather than recovered.*\n//m; s/^(  active shared rulings +)80/${1}78/m' "$d/docs/advisor-project-surface-architecture.md"; record "NEG ruling axis loses the NEW row (sums to 78)" 1 "ruling axis sums to 78, shared IDs 80" runlocal "$d"
d=$(owner_copy H3b); perl -0pi -e 's/^(  n\/a \(new\) +)19/${1}18/m; s/LIFE-4k · LIFE-4l · HOST-1 —/LIFE-4k · LIFE-4l —/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG deployed axis loses HOST-1 (sums to 79)" 1 "deployed axis sums to 79, shared IDs 80" runlocal "$d"

# ---- LIFE-4l // one obligation, one marked payload ----
# The invariant is registered in the owner registry, stated in the shared owner + resolved root, and carried by
# the generated advisor bootstrap. Each carrier is guarded separately, because each is independently droppable:
# a registry row with no carrier claims coverage nothing provides, and a carrier with no row is the
# unregistered template-only addition this architecture exists to prevent.
d=$(owner_copy L3ej); perl -0pi -e 's/\*\*One obligation, one marked payload\.\*\*//g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the one-obligation/one-marked-payload invariant" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3ek); perl -0pi -e 's/\*\*Move is not copy\*\*/A copy is a move/g' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG advisor-bootstrap loses the move-is-not-copy distinction" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3el); perl -0pi -e 's/\*\*Recipient lifecycle does not mirror onto provenance\.\*\*//g' "$d/$PROCEDURE_REL"; record "NEG procedure loses the no-mirroring-onto-provenance rule" 1 "routed-instance lifecycle clause(s) missing or stale" runlocal "$d"
d=$(owner_copy L3em); perl -0pi -e 's/LIFE-4l/LIFE-4x/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG registry loses the LIFE-4l artifact-instance row" 1 "advisor-surface recovery clause(s) missing" runlocal "$d"

# ---- READ-2 // mount-receipt expected-surface identity ----
# The failure these reproduce actually happened: another surface's CURRENT, VALID bootstrap was mounted on a
# live Project, passed standing-source cardinality AND in-body version, and was caught only from the displayed
# label. A mount receipt therefore proves three independent facts, and the guard checks each SCOPED to the
# READ-2 row / mount-receipt block — both carriers say "fresh thread" in unrelated prose, so a whole-file
# match would be satisfied by text that has nothing to do with a mount.
record "POS READ-2 three-fact mount receipt intact" 0 "ALL CHECKS PASSED" runlocal "$OWNER"
d=$(owner_copy R2a); perl -0pi -e 's/expected H1/declared heading/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG expected H1 / role identity limb removed" 1 "{expected-H1/role limb}" runlocal "$d"
# R2b renames the token EVERYWHERE in the owner doc, so it also strips A10's explicit exclusion sentence.
# R2j removes ONLY the bootstrap branch's positive clause and leaves every other mention standing. The two
# are complementary by diagnostic: R2b uniquely trips A10's exclusion limb, which R2j does not.
d=$(owner_copy R2b); perl -0pi -e 's/INDEX_CANONICAL_LOCATOR/INDEX_PATH/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG locator token renamed across the owner doc" 1 "arch:{A10 bootstrap-field-exclusion}" runlocal "$d"
d=$(owner_copy R2c); perl -0pi -e 's/distinguishing\s+clause/clause/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG fresh-thread distinguishing-content limb removed" 1 "{intended-revision distinguishing-content limb}" runlocal "$d"
d=$(owner_copy R2d); perl -0pi -e 's/(\| READ-2 \|)/${1} Verify standing-source cardinality and mounted content\/version only./' "$d/docs/advisor-project-surface-architecture.md"; record "NEG cardinality + version declared sufficient" 1 "{STALE two-fact receipt (cardinality + version only)}" runlocal "$d"
d=$(owner_copy R2e); perl -0pi -e 's/(\| READ-2 \|)/${1} The displayed filename is the authoritative source identity./' "$d/docs/advisor-project-surface-architecture.md"; record "NEG displayed label elevated to identity evidence" 1 "{STALE label elevated to authoritative identity}" runlocal "$d"
d=$(owner_copy R2f); perl -0pi -e 's/FRESH\s+thread\s+proves\s+the\s+same\s+expected\s+surface\s+identity/thread proves the revision/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A6 loses its remount receipt obligation" 1 "arch:{A6 fresh-thread identity obligation}" runlocal "$d"
# The bootstrap receipt requires version AND distinguishing content, and rollback is a DIFFERENT carrier:
# a mounted index holds neither INDEX_CANONICAL_LOCATOR nor a version banner, so importing the bootstrap-only
# fields would make A10 unverifiable rather than rigorous. Each mode is independently droppable.
d=$(owner_copy R2g); perl -0pi -e 's/in-body\s+version/loaded revision/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG in-body-version limb removed" 1 "{in-body-version limb}" runlocal "$d"
d=$(owner_copy R2h); perl -0pi -e 's/in-body version \*\*AND\*\* one distinguishing clause/in-body version or one distinguishing clause/; s/A2  a fresh thread reads the bootstrap first and reports ALL of/A2  a fresh thread reads the bootstrap first and reports/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A2 weakened from AND to OR" 1 "{version-AND-distinguishing conjunction}" runlocal "$d"
d=$(owner_copy R2i); perl -0pi -e 's/a bootstrap version banner/a banner/g' "$d/docs/advisor-project-surface-architecture.md"; record "NEG rollback collapsed into the bootstrap-only contract" 1 "{rollback-carrier field-absence limb}" runlocal "$d"
# THE BYPASS these four exist for: each region names INDEX_CANONICAL_LOCATOR TWICE in opposite roles — the
# bootstrap branch REQUIRES it, the rollback branch says an index does NOT carry it. A generic token search is
# satisfied by the negative sentence, so the operative requirement could be deleted while the guard stayed
# green. Each removes ONLY the positive clause and leaves the field-absence sentence intact.
d=$(owner_copy R2j); perl -0pi -e 's/, and the exact `INDEX_CANONICAL_LOCATOR` it declares//' "$d/docs/advisor-project-surface-architecture.md"; record "NEG owner loses positive locator, keeps field-absence" 1 "arch:{positive bootstrap exact-locator requirement}" runlocal "$d"
d=$(owner_copy R2k); perl -0pi -e 's/plus the exact INDEX_CANONICAL_LOCATOR this\s+surface declares/plus the declared map/' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG bootstrap loses positive locator, keeps field-absence" 1 "advisor-bootstrap:{positive bootstrap exact-locator requirement}" runlocal "$d"
d=$(owner_copy R2l); perl -0pi -e 's/ and the exact `INDEX_CANONICAL_LOCATOR` naming \*this\* index//' "$d/templates/_INDEX-project.template.md"; record "NEG index healthy branch loses positive locator" 1 "_INDEX:{healthy-branch positive exact-locator requirement}" runlocal "$d"
d=$(owner_copy R2m); perl -0pi -e 's/in-body version \*\*and\*\* a distinguishing clause/in-body version or a distinguishing clause/' "$d/templates/_INDEX-project.template.md"; record "NEG index healthy branch loses version AND conjunction" 1 "_INDEX:{healthy-branch version AND distinguishing conjunction}" runlocal "$d"
# A fresh thread can show the mounted index and the restored behavior; it can never show what was pasted into
# the Instructions field. Collapsing the planes lets a correct index certify a wrong Instructions repaste.
d=$(owner_copy R2n); perl -0pi -e 's/(\| READ-2 \|)/${1} A fresh thread proves the exact frozen Instructions bytes./' "$d/docs/advisor-project-surface-architecture.md"; record "NEG rollback evidence planes collapsed" 1 "{STALE fresh thread claimed to prove frozen Instructions bytes}" runlocal "$d"
# THREE modes, not two. A connector-failure fallback keeps the thin Instructions and the mounted bootstrap
# and adds a CURRENT index copy; A10 repastes a FROZEN full Instructions canonical and mounts a FROZEN index.
# Merging them makes an ordinary outage look like a failed rollback, or forces an unnecessary architecture
# migration to satisfy the template. R2q and R2r alter A10 ONLY — the READ-2 row and both templates keep the
# equivalent prose, which is exactly how A10 could otherwise decay to a behavioral-only test unnoticed.
d=$(owner_copy R2o); perl -0pi -e 's/no\s+full\s+Instructions\s+canonical\s+is\s+repasted/the frozen full Instructions canonical is repasted/gi' "$d/templates/_INDEX-project.template.md"; record "NEG fallback collapsed into A10 rollback" 1 "_INDEX:{fallback no-repaste clause}" runlocal "$d"
d=$(owner_copy R2p); perl -0pi -e 's/the\s+expected\s+temporary\s+Source\s+set\s+is\s+bootstrap\s+\+\s+fallback\s+index/the Source set is unchanged/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A7 loses the fallback Source-set obligation" 1 "arch:{A7 fallback Source-set obligation}" runlocal "$d"
d=$(owner_copy R2q); perl -0pi -e 's/OPERATOR-SIDE\s+INSTALLATION\s+EVIDENCE:\s+the\s+expected\s+rollback\s+Source\s+set\s+and\s+cardinality/Evidence: the Source set/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A10 loses its operator-installation plane" 1 "arch:{A10 operator-installation plane}" runlocal "$d"
d=$(owner_copy R2r); perl -0pi -e 's/the\s+exact\s+frozen\s+index\s+identity\s+where\s+byte\s+identity\s+is\s+load-bearing\.\s+FRESH-THREAD/nothing further. FRESH-THREAD/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A10 loses its exact frozen-index identity limb" 1 "arch:{A10 frozen-index identity obligation}" runlocal "$d"
# BRANCH ISOLATION. Each of these deletes a FALLBACK-ONLY obligation and leaves the healthy and rollback
# clauses fully intact — those clauses say "expected H1", "fresh thread" and "distinguishing" too, so before
# the fallback clause was cut out and matched on its own, every one of these mutations passed the checker.
# R2v additionally leaves the index's rollback clause carrying equivalent H1 / distinguishing language.
d=$(owner_copy R2s); perl -0pi -e 's/(CONNECTOR-FAILURE FALLBACK RECEIPT.*?)expected index H1 \/ surface \/ role plus one distinguishing mapped path or clause — checked in a FRESH thread/${1}verified/s' "$d/docs/advisor-project-surface-architecture.md"; record "NEG owner fallback clause loses own-body identity" 1 "{fallback own-body identity limb}" runlocal "$d"
d=$(owner_copy R2t); perl -0pi -e 's/That\s+fallback\s+index\s+proves\s+its\s+own\s+H1\s+\/\s+surface\s+\/\s+role\s+plus\s+one\s+distinguishing\s+mapped\s+path\s+or\s+clause,\s+in\s+a\s+fresh\s+thread\./That fallback index is verified./' "$d/templates/advisor-project-bootstrap.template.md"; record "NEG bootstrap fallback clause loses own-body identity" 1 "{fallback own-body identity limb}" runlocal "$d"
d=$(owner_copy R2u); perl -0pi -e 's/and\s+the\s+copy\s+is\s+retired\s+when\s+live\s+access\s+returns/and the outage ends/' "$d/docs/advisor-project-surface-architecture.md"; record "NEG A7 loses the fallback retirement obligation" 1 "arch:{A7 fallback retirement obligation}" runlocal "$d"
d=$(owner_copy R2v); perl -0pi -e 's/Prove this index.s own H1 \/ surface \/ role plus one distinguishing mapped path or clause in a fresh thread/Prove the index is current/' "$d/templates/_INDEX-project.template.md"; record "NEG index fallback loses own-body identity, rollback intact" 1 "_INDEX:{fallback own-body identity clause}" runlocal "$d"

# ---- OPTIONAL: real workspace map (path-driven, off by default) ----
if [ -n "${REAL_ECOLOGY_MAP:-}" ]; then
  CS_FIXTURE_ROOT= record "OPT --all real ecology" 0 "ALL CHECKS PASSED (--all)" bash "$REPO/protocol/check.sh" --all "$REAL_ECOLOGY_MAP"
else
  echo "  (optional real-ecology --all test skipped; set REAL_ECOLOGY_MAP=<map.json> to enable)"
fi

echo; echo "=== $OUT ==="; cat "$OUT"
echo; echo "PASS=$PASSES  FAIL=$FAILS"
[ "$FAILS" -eq 0 ]
