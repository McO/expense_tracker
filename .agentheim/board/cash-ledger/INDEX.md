# Cash Ledger — Index (task board)

Catalog of this bounded context's tasks by status.

> Updated by: `modeling` (tasks), the lifecycle verbs (promote / claim / complete / capture / dismiss / bounce / reroute).
> Hand-edits are fine but the verbs will append at the section markers below.

---

## Tasks by status

<!-- task-counts:start -->
- **Backlog:** 3
- **Todo:** 0
- **Doing:** 0
- **Done:** 18
<!-- task-counts:end -->

### Todo
<!-- todo-list:start -->
<!-- todo-list:end -->

### Doing
<!-- doing-list:start -->
<!-- doing-list:end -->

### Done (most recent first; older entries kept for prior-art search)
<!-- done-list:start -->
- **cash-ledger-y6fbc** — Autocomplete the transaction title from history when entering an expense (feature) — `done/cash-ledger-y6fbc-autocomplete-title-from-history.md`
- **cash-ledger-d55k2** — Record a cash exchange between two accounts of different currencies as two linked transactions, entered as both amounts and kept out of statistics (feature) — `done/cash-ledger-d55k2-record-cash-exchange.md`
- **cash-ledger-my7ez** — Every amount on screen follows the phone's number format and the currency's decimals (feature) — `done/cash-ledger-my7ez-locale-aware-amount-display.md`
- **cash-ledger-yc1h3** — Amount input follows the phone's number format and the currency's decimals, tolerating the other separator, symbols and spaces (feature) — `done/cash-ledger-yc1h3-locale-aware-amount-input.md`
- **cash-ledger-ajxaq** — Each currency has its own number of decimal places (ISO for built-ins, editable for custom currencies) (feature) — `done/cash-ledger-ajxaq-currency-decimal-places.md`
- **cash-ledger-ssybq** — Show the app version and build number at the bottom of the home drawer (feature) — `done/cash-ledger-ssybq-show-version-in-drawer.md`
- **cash-ledger-m47az** — Export saves the CSV through Android's save dialog, so the app needs no storage permissions (refactor) — `done/cash-ledger-m47az-export-via-system-save-dialog.md`
- **cash-ledger-hzqaa** — Import a CSV file the app exported into a chosen account, skipping exact duplicates (feature) — `done/cash-ledger-hzqaa-import-own-csv-export.md`
- **cash-ledger-k6d4w** — Store transactions under the `transactions` key, migrating the old `expenses` key once (feature) — `done/cash-ledger-k6d4w-migrate-expenses-key-to-transactions.md`
- **cash-ledger-ydqbw** — Use Account and Transaction consistently in code and on screen (no Wallet, Movement or Expense-for-record) (refactor) — `done/cash-ledger-ydqbw-account-and-transaction-naming.md`
- **cash-ledger-f150f** — Account and currency management screens use the category list style (popup menu per item, extended add button) (refactor) — `done/cash-ledger-f150f-management-lists-category-style.md`
- **cash-ledger-p53v9** — Make the summary card's money colors work in dark mode (bug) — `done/cash-ledger-p53v9-summary-card-dark-mode-colors.md`
- **cash-ledger-apzzm** — A movement's currency is always its wallet's; drop the global default currency; deleting a wallet deletes its movements after a confirm (feature) — `done/cash-ledger-apzzm-wallet-owns-currency-and-delete.md`
- **cash-ledger-bktw5** — Add a Statistics screen with the four quick-glance cash statistics for the selected wallet (feature) — `done/cash-ledger-bktw5-quick-glance-statistics-screen.md`
- **cash-ledger-vsszp** — Enter movements as a signed amount with a ± toggle, correct a wallet's balance from the counted cash, and flag categories that don't count in statistics (feature) — `done/cash-ledger-vsszp-movement-kinds-ui.md`
- **cash-ledger-qjysm** — Replace the top-up/correction kinds with signed amounts plus a per-category "count in statistics" flag (feature) — `done/cash-ledger-qjysm-signed-amount-and-category-flag.md`
- **cash-ledger-s2v1q** — Add top-up and correction movement kinds to the model, totals and CSV export (no UI) (feature) — `done/cash-ledger-s2v1q-movement-kinds-model-totals-export.md`
- **cash-ledger-ngxsa** — Record the existing CSV export as an ADR (per-wallet date range to Downloads, for MoneyMoney) (decision) — `done/cash-ledger-ngxsa-record-csv-export.md`
<!-- done-list:end -->

Current-month entries stay live in full — the nominal ~30-entry figure
(`lib/index-rotation.mjs`'s `DEFAULT_CAP_ENTRIES`) is a steady-state target, not a hard cap, so a
busy month can legitimately hold well past 30 live entries (ADR-0039); rotation never splits a
month. Once a whole month closes and rotation rolls it out, this header is rewritten in place to
name the archive location (ADR-0047) and the block above holds only the still-live entries.
Rolled-out months land verbatim, newest-on-top, in `done-archive/YYYY-MM.md` — the same
cap-and-roll convention ADR-0039 established for `protocol.md` (agentic-workflow-r2c7m), applied
here to the INDEX done-list (agentic-workflow-c8j3w). Rotation never touches the actual
`done/<task-id>-<slug>.md` files or the `**Done:** N` lifetime count above, so `depends_on`/
`blocks` resolution and the dashboard search corpus (ADR-0023) are unaffected; `modeling`'s
prior-art matcher additionally checks `done-archive/` when present.

### Backlog
<!-- backlog-list:start -->
- **cash-ledger-nsfpb** — Show a small sparkline of daily cash out next to the burn rate on the Statistics screen (feature) — `backlog/cash-ledger-nsfpb-statistics-burn-rate-trend-sparkline.md`
- **cash-ledger-ynzz8** — Tap a category in the spending mix to list its transactions for the selected period (feature) — `backlog/cash-ledger-ynzz8-statistics-category-drill-down.md`
- **cash-ledger-mae4v** — Full backup and restore of all accounts, transactions, categories and currencies to a file (feature) — `backlog/cash-ledger-mae4v-full-backup-and-restore.md`
<!-- backlog-list:end -->

## Pointers

- Done-list archive (entries rolled out beyond the live cap, if any): `done-archive/YYYY-MM.md` (ADR-0039 convention, agentic-workflow-c8j3w)
- Knowledge half (ADRs / research / concepts / BC README) for this BC: `../../knowledge/contexts/<bc-name>/INDEX.md`
