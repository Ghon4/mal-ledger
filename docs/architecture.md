# Ledger architecture notes (Part 2)

Staff take-home — architectural decisions arising from the in-memory ledger implementation. This document does not restate the scenario stream or Part 1 rule text.

## Append-only at scale

**What breaks first at ~100x volume.** The hot path is not raw append throughput; it is *re-evaluation*. Every back-valued posting walks closed days forward, re-deriving closings and possibly appending fees or fee reversals. At 100x accounts and 100x daily posts, a single late value-dated correction fans out into O(days x accounts) work if naively global, or O(days) per account if correctly scoped. CPU and lock duration on the affected account dominate before disk does.

**Where unbounded state accumulates.** The entry log grows without bound by design. Derived projections (per-day closing cache, open-fee index, active-hold map) are rebuildable but, if materialised eagerly for every historical day, also grow linearly with time. Authorization objects that remain `OPEN_AT_WINDOW_END` without a lifecycle sweeper become a second unbounded set.

**Cheapest structural deferral.** Keep the log append-only, but add (1) a per-account checkpoint of the last fully closed value day plus a compact fee-open bitset, and (2) asynchronous projection rebuild limited to `value_date...checkpoint` for the touched account only. That defers both full replays and global locks without introducing mutation of history.

## Value-dated entries in production

**Operational / regulatory surface (UAE-licensed bank).** Value dating changes the economic day of a posting: interest, fees, statements, and customer communications can all disagree with the booking calendar. Under CBUAE expectations, back-valued corrections that create or remove fees/interest are consumer-affecting events. They must be attributable, explainable on statements, and reconcilable for GL and external audit. Silent edits are unacceptable; compensating entries are the control language.

**One control before go-live.** Mandate a *value-date adjustment ticket*: every back-valued post beyond a small same-day window requires dual control (maker/checker), an immutable reason code, and an automatic customer notification when fees or interest change by more than a configured threshold. The ledger already appends compensating rows; the control ensures humans authorise the economic rewrite.

## Authorization lifecycle

Ways an authorization can end **other than** a matching settlement:

| End state | Real-world scenario | Mandated system behaviour |
| --- | --- | --- |
| **Expiry / release** | Merchant never captures; hold TTL elapses | Auto-release hold; status `EXPIRED`; no ledger debit; notify available-balance listeners |
| **Merchant reverse / void** | Auth cancelled before capture | Release hold; status `VOIDED`; audit link to scheme message |
| **Decline at request** | Insufficient available at auth time | Status `DECLINED`; no hold; decision is final for that auth id |
| **Force post / advice** | Offline acceptance without prior auth | Separate advice posting path; do not invent a fake auth; reconcile as exception |
| **Partial reverse of hold** | Incremental release before capture | Reduce hold amount via new auth-lifecycle event (append-only); never edit the original hold row |
| **Open at window / ops sweep** | Still active at cut-off | Mark `OPEN_AT_WINDOW_END`; ops playbook to expire, chase merchant, or convert to manual review — not a silent settle |
| **Dispute / compensation after bad decline** | Customer declined due to later-corrected posting | Do **not** recompute the historical decline into an approval; open dispute case and optional goodwill credit |

Path dependence matters: real-time declines are facts. Restating the ledger for fees and interest must not rewrite authorization history.

## What you cut and why

| Simplification | Production risk deferred |
| --- | --- |
| In-memory only, no persistence | Durability, multi-node identity, crash recovery |
| Single-threaded replay | Concurrent postings, idempotency keys, fencing |
| One fee constant (AED) | Multi-currency fee schedules, FX, waiver products |
| No scheme messaging (ISO 8583/20022) | Auth matching, late presentment, chargebacks |
| Interest capitalised once at window end | Periodic capitalisation, already-posted adjustment entries |
| No statement / notification layer | Customer communication when back-value changes fees |
| No GL / double-entry chart of accounts | Bank-wide accounting, suspense, P&L fee income |
| Flag-gated fee reversal policy | Full product matrix for fee waiver vs automatic reversal |

These cuts keep the core auditable and defensible. Each deferred risk maps to a concrete next increment once the append-only model is proven.
