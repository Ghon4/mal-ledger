# mal_ledger

![tests](https://github.com/Ghon4/mal-ledger/actions/workflows/tests.yml/badge.svg)
In-memory account ledger core (Mal Staff SE take-home). Pure Dart, no web/DB/UI.

## Run the replay

```bash
dart pub get
dart run bin/replay.dart
```

Output sections:

1. **AS-KNOWN** — per booking-day close for ACC-001 / ACC-002: closing ledger, available, fees booked that day, observational interest, auth summary.
2. **AUTH / ERROR HIGHLIGHTS** — Day-2 pre-fee after E7, Auth-B decision point, Auth-Z rejection errors.
3. **FINAL RESTATED INTEREST** — cumulative-rounded daily accruals and Day-6 capitalisation; final closings after cap.

## Tests

```bash
dart analyze
dart test
```

Expect **exactly one** skipped test: `INTENTIONAL FAIL: Auth-B decision is path-dependent` (see the inline comment in that file and item 15 in `AMBIGUITIES.md`). It is skipped rather than left failing so the suite can run in CI; the assertion it would make is still written down in the file. All acceptance tests pass, and rejected criteria are named `REJECTED: ...` and assert the *correct* behaviour.

## Docs

| File | Purpose |
| --- | --- |
| [NUMBERS.md](NUMBERS.md) | Constants and why not half |
| [AMBIGUITIES.md](AMBIGUITIES.md) | Ambiguities and resolutions |
| [REJECTED.md](REJECTED.md) | Wrong acceptance criteria + abandoned approaches |
| [WORKLOG.md](WORKLOG.md) | Timestamped build log |
| [docs/architecture.md](docs/architecture.md) | Part 2 architecture (also PDF) |

## Layout

- `lib/` — Money, Ledger, Authorization, DayClose, Interest, Instalment, Replay
- `bin/replay.dart` — six-day scenario runner
- `test/` — one test per acceptance criterion + intentional fail
