# Hosei final38 (2026-12-16) — full-chain re-audit fixes (chainfix2); Web master99 + final37 content included

Use this package only. final37 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged; the 1.0.2
train is still open — the CI run produces the next build
number after build 38).

## What this package contains

final37 (chain-audit fixes A/B/C(b): native queue cap 100→500,
judged-only evidence pruning, no drain while geo OFF) PLUS the
chainfix2 fixes below. Native code is identical to final37
except one stale doc comment (queue cap wording). Login paths
untouched; CapacitorHttp stays OFF; CLMonitor stays gated OFF.

## chainfix2 fixes (Web master99, all verified on desk harnesses)

1. Accuracy band (audit class 1): a fix whose measured point is
   outside every judgement circle but within its own accuracy
   of a circle is no longer treated as definite "outside". It
   is noted as timestamp-only "ev" evidence (same as >250m
   coarse fixes). Before, one indoor fix (error 65–165m) could
   close a real stay and turn a present student absent.
2. Fence seam (class 2): building 19's judgement circle stuck
   out of every fence by 13m (found by recomputing all 50
   circles against all 12 fences). campus-south fence radius
   275 → 330m, restoring the design rule (distance + building
   radius + 40m).
3. Online courses (judgement stage): courses whose catalog
   room says オンライン (117 scheduled courses not covered by
   the __ONDEMAND list) are never auto-judged; a false auto
   record for one is withdrawn. Attending from home can no
   longer produce an automatic absence.
4. Drain hardening (recovery stage): one throwing event in a
   drained batch no longer wedges the batch flag (which
   suppressed ALL judging afterwards) or loses the remaining
   events; events are handled one by one.
5. Guest evidence adoption (retention stage): evidence drained
   while logged out lands under the guest key; on the next
   account load it is merged into the account's evidence log
   instead of being stranded forever.
6. Evidence-log per-day cap 300 → 600 so a fix-heavy day
   cannot push out the morning evidence for period 1.

## Not fixed (recorded honestly)

- Period start times use the Ichigaya table for all campuses
  (the app's own research note says Tama/Koganei/Saturday
  differ). No verified per-campus values exist in the app or
  its data, so the table was NOT rewritten on guesswork.
- 43 scheduled courses sit at Yaesu (no GEO circle, no fence).
  Adding one needs source-verified coordinates (standing
  rule: no fabricated coordinates). Same-day campus evidence
  plus a Yaesu class could still produce a wrong absence.
- WhenInUse permission cannot relaunch a terminated app
  (iOS platform limit; the settings UI already warns).

## Verification (desk only — NOT device proof)

- harness99 (new, chainfix2): 8/8 PASS; master98 A/B fails
  T1/T2/T4/T5 and crashes on T3 (the wedged-batch bug itself).
- Regressions on master99: harness93 31/31, harness97 11/11,
  harness98 10/10.
- Fence coverage recomputed numerically: all 50 building
  circles now inside at least one fence.
- Completion still requires Yasuhiro's real device on a real
  class day (present AND absent) plus Google+Apple login.
