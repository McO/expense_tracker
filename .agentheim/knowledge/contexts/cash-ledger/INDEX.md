# Cash ledger — Index (knowledge)

Catalog of ADRs, research, and concept synthesis pages scoped to this bounded context.

> Updated by: `work` (BC-scoped ADRs, concept page links), `research` (BC-scoped reports).
> Hand-edits are fine but the skills will append at the section markers below.

---

## ADRs scoped to this BC

<!-- adr-local:start -->
- **ADR-0013** — A cash exchange is two linked transactions (shared exchangeId) in the built-in Exchange category, outside statistics; both amounts stored, the rate derived for display only. — `decisions/0013-exchange-as-two-linked-transactions.md`
- **0009** — Export saves through the system save dialog; the app holds no storage permissions (amends 0005) — 2026-11-05 — `../../decisions/0009-export-via-system-save-dialog-no-permissions.md`
- **0008** — Persisted keys may be renamed by a guarded copy-then-delete migration (amends 0004; prose-only, unenforced) — 2026-11-05 — `../../decisions/0008-persisted-keys-may-be-renamed-by-guarded-copy-then-delete-migration.md`
- **0007** — Movements are signed amounts with a per-category statistics flag — 2026-11-04 — `../../decisions/0007-movements-are-signed-amounts-with-a-per-category-statistics-flag.md`
- **0006** — Movement kinds are TransactionType values; correction direction is two internal values — 2026-11-04 — `../../decisions/0006-movement-kinds-and-correction-direction.md`
- **0005** — Per-wallet date-range CSV export to Downloads, shaped for MoneyMoney import — 2026-11-04 — `../../decisions/0005-per-wallet-date-range-csv-export-to-downloads-for-moneymoney.md`
<!-- adr-local:end -->

## Research touching this BC

<!-- research-local:start -->
<!-- research-local:end -->

## Concepts (opt-in synthesis pages)

<!-- concepts:start -->
<!-- concepts:end -->

## Pointers

- BC README (ubiquitous language, invariants): `README.md`
- Task board (tasks by status) for this BC: `../../../board/cash-ledger/INDEX.md`
