# REJECTED.md

## Wrong acceptance criteria (with computed numbers)

### AC2 — “E7 causes exactly one overdraft fee, on Day 2” — REJECTED

After E7 (value_date Day 2), past-day re-eval books:

| Value day | Pre-fee closing | Fee? |
| --- | --- | --- |
| 2 | −370.00 | **yes −25.00** → −395.00 |
| 3 | +5.00 | no |
| 4 | −180.00 | **yes −25.00** → −205.00 |

EOD Day 5 then books a third fee (−205 → **−230.00**).  
Correct statement: E7 causes fees on **Day 2, Day 4, and Day 5**.

### AC6 — “After E9, all balances and fees return to pre-E7” — REJECTED

- **Net** restated ledger (pre-cap) returns to 465.00 — same as end of Day 4 pre-E7.
- **History does not**: E7, E9, three fees, three fee reversals remain forever (append-only).
- **Auth-B** stays DECLINED (decided at −205.00); cannot be undone by restatement.
- **As-known Day 5** was −230.00; final restated Day 5 is 465.00.

“Net returns, history doesn’t.”

### AC7 — “Three BHD instalments each 3.334” — REJECTED

Correct split: **3.334 + 3.333 + 3.333** (sum 10.000).  
Three × 3.334 = 10.002 (breaks conservation).

### AC8 — “If rounded dailies don’t sum to capitalised, discard remainder” — REJECTED

Cumulative rounding makes `sum(daily) == capitalised` by construction (ACC-001: **1.02**). Discarding a remainder would violate the brief’s exact-sum rule and underpay the customer.

---

## Correct criteria (kept)

| # | Verdict | Number |
| --- | --- | --- |
| 1 | CORRECT | Day 2 before fee = **−370.00** |
| 3 | CORRECT | Auth-A settlement **185.00** accepted |
| 4 | CORRECT | Auth-Z rejected; Day 4 closing stays **465.00** |
| 5 | CORRECT | Hold semantics (Auth-A: ledger 250 / available 50); Auth-B declined |

---

## Approaches abandoned mid-build

1. **Keep overdraft fees forever (no reversal)** — Simpler flag-off path, but for E7→E9 (bank error) it conflicts with CBUAE-style consumer protection. Kept as `kFeeReversalEnabled = false` demo only.
2. **Last-day interest plug** — Adjust Day 6 by ±1 fils so rounded dailies match `round(total)`. Abandoned for cumulative rounding, which never needs a plug and never discards.
3. **Monolithic `LedgerEngine` class** — Would ship faster but tangle fee/auth/interest for live defense. Replaced by Approach 2 thin modules.
