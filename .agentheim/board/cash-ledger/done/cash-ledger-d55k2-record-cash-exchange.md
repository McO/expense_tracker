---
id: cash-ledger-d55k2
title: Record a cash exchange between two accounts of different currencies as two linked transactions, entered as both amounts and kept out of statistics
status: done
type: feature
context: cash-ledger
created: 2026-11-15
completed:
depends_on: [design-system-001, cash-ledger-yc1h3]
blocks: []
tags: [exchange, transaction, currency, ledger-category]
related_adrs: [ADR-0004, ADR-0007, ADR-0013]
related_research: []
prior_art: [cash-ledger-qjysm, cash-ledger-yc1h3, cash-ledger-ajxaq, cash-ledger-hzqaa]
---

## Why

Abroad, the owner swaps cash for cash, for example 200 € at a bureau for 6.800 ₺. Today there is no honest way to record it:
- logging it as spending plus income distorts the statistics;
- logging it as two top-ups loses the connection between the two sides.

Exchange is the last unbuilt transaction kind in the vision, and its open question ("Exchange: when, and how is the received rate recorded?") is answered by the owner's decisions below.

## What

**An exchange is two linked transactions** (the owner's decisions of 2026-11-15):
- **The two sides:**
  - **Source side:** money out (`expense`) in the *from* account, in that account's currency, for the amount handed over.
  - **Target side:** money in (`income`) in the *to* account, in that account's currency, for the amount received.
- **Link:** both carry the same new optional `exchangeId` field.
  - Stored JSON without the field loads as a normal transaction (ADR-0004: tolerant `fromJson`, no migration).
  - `toJson` writes the field only when it is set.
- **Category:** both sides use a new built-in ledger category, **Exchange**.
  - It is defined like `Category.topUp` / `Category.correction`, with `countsInStatistics: false` and an emoji such as 💱.
  - Exchanges move both balances, and so "leftover foreign cash", but never count as spending or income in totals, burn rate, spending mix or the savings rate.
  - It is added non-destructively on existing installs with a new flag. Don't reuse `categories_ledger_ensured_v1`; bump it to e.g. `categories_ledger_ensured_v2` (see the AGENTS.md gotcha).
- **Entry:** both amounts.
  - The owner enters what was handed over and what was received. **Only those two amounts are stored; there is no rate field.**
  - The form shows the implied rate read-only, e.g. "1 € = 34,00 ₺", in the phone's number format with sensible precision, up to 4 decimals.
  - This is never a conversion (vision non-goal 5): no balance is ever converted, and the rate is display-only.
- **Fees:** none as a separate field. Any bureau fee is implicitly in the two amounts.
- **The form:** a new drawer entry, **Exchange**, opens its own form, similar to how Correct balance has its own entry.
  - Fields: *From* account and the amount given, *To* account and the amount received, date (default today), an optional note used as the title/description, and the read-only implied rate.
  - **Amount fields:** use the shared `AmountField` (cash-ledger-yc1h3), with each side's own currency decimals and the phone locale.
  - **Validation:**
    - from ≠ to;
    - the two accounts must have **different currencies** (a same-currency move is a transfer, which is not modeled);
    - both amounts > 0.
  - Saving creates both transactions in one write. Amounts are rounded with `Currency.roundAmount`.
- **Edit and delete as a pair:**
  - Opening either side, from the list, recents or detail, shows it as an exchange: e.g. "Exchanged 200,00 € → 6.800,00 ₺ (1 € = 34,00 ₺)".
  - Editing either side edits both, through the Exchange form pre-filled.
  - Deleting either side, including swipe-to-delete in recents, deletes both after one confirm that says the other side goes too.
  - A side whose partner is missing behaves like a normal Exchange-category transaction.
- **CSV:**
  - **Export:** unchanged. Each account's export contains only its own side, with the Exchange category's export name, so MoneyMoney sees an outflow in one cash account and an inflow in the other.
  - **Import:** importing a side does not restore the link. It lands as a normal transaction in the Exchange category; acceptable and documented.
- **Docs:** AGENTS.md covers the Exchange model, the new flag, `exchangeId` and the form.
- **ADR:** draft one recording "exchange = two linked transactions, both amounts stored, rate derived for display only, outside statistics". It complements ADR-0007.

## Acceptance criteria

- [ ] Transactions round-trip `exchangeId` (unit test), and JSON without it loads with `exchangeId == null`.
- [ ] On a fresh install and on an existing install (one with `categories_ledger_ensured_v1` already set), the Exchange category exists after load, with `countsInStatistics == false`, and no existing category is changed. Unit-tested.
- [ ] **Widget test:** in the Exchange form, from EUR account 200 to TRY account 6800 with de_DE locale.
  - It shows the implied rate `1 € = 34,00 ₺`, or the equivalent in the chosen display format.
  - Saving creates exactly two transactions: −200 EUR in the EUR account, +6800 TRY in the TRY account, both in the Exchange category, with the same non-null `exchangeId`.
- [ ] **Validation, widget-tested:**
  - same account → error, nothing saved;
  - two accounts with the same currency → error, nothing saved;
  - a zero or empty amount → error, nothing saved.
- [ ] **Statistics, unit-tested:** an exchange changes both account balances by its amounts but leaves income/expense totals, burn rate, spending mix and savings rate unchanged.
- [ ] **Deleting one side deletes both** after a confirm that mentions the other side. Widget- or service-tested.
- [ ] **Editing either side** opens the Exchange form pre-filled with both amounts; saving updates both transactions and keeps their `exchangeId`. Tested.
- [ ] **CSV export** of the EUR account contains the −200 row with the Exchange export name, and the TRY account's export contains the +6800 row. The existing export tests pass unchanged.
- [ ] `flutter test` and `flutter analyze` pass, and AGENTS.md is updated.
- [ ] On the emulator, the Exchange form and how an exchange appears in lists and detail look clear and fit the styleguide. [human-eye]

## Notes

- **Owner decisions, 2026-11-15:**
  - two linked transactions;
  - both amounts entered, rate derived for display only;
  - no separate fee field;
  - kept out of statistics like Top-up;
  - its own drawer entry.
- **Not covered:** a same-currency move between two cash accounts (a "transfer"). The form rejects it; capture a separate task if it's ever needed.
- **Vision:** the open Exchange question is resolved by this task, and the Exchange ubiquitous-language entry is updated to "two linked transactions" (done during modeling).
- **Styleguide gate:** satisfied (design-system-001 is done).

## Verifier note (iteration 1)

**REASONS:**
- The criterion "Editing either side opens the Exchange form pre-filled with both amounts; saving updates both transactions and keeps their exchangeId" is only partly covered by `test/exchange_test.dart:195`.
  - **Pre-fill:** the test opens the target side but only checks that the *given* field reads `200,00`. It never checks that the received field is pre-filled with `6800,00`. It then types over the received field, so a broken received pre-fill would still pass.
  - **Pair update:** the only edited value is the received amount, which belongs to the opened side (id `2`). The partner (id `1`) is checked only for its exchangeId, which it would keep even if it were never rewritten. So "saving updates both transactions" is untested.
- All other criteria check out:
  - 131 tests pass and analyze is clean.
  - exchangeId round-trip and legacy JSON.
  - The v2 flag; the category is present on fresh and existing installs.
  - The de_DE save test, the validation tests and the statistics test.
  - Delete removes both sides, with the confirm text.
  - CSV export rows; no CSV test weakened.
  - All edit and swipe-delete paths.
  - Saving uses `roundAmount`; no rate is stored anywhere.
  - AGENTS.md is updated.

**SUGGESTED_FIX:**
1. In the edit widget test, assert that the received field is pre-filled with `6800,00`.
2. Change a value that also applies to the partner (e.g. the given amount or the note), and assert that the transaction with id `1` was actually rewritten (its amount or description).
3. Optional:
   - (a) `deleteConfirmText` says "the other side will be deleted too" even when the partner is missing; it should check that a partner exists.
   - (b) Extend README_DELTA with replace ops: the BC README's Transaction bullet still calls Exchange a "nice-to-have", its Category bullet names only the v1 flag, and Key commands has no "Record exchange".

**ITERATION_HINT:** likely-fixable

## Outcome

A cash exchange is recorded as two linked transactions (ADR-0013).

**Model**
- **`Category.exchange` (💱):** `countsInStatistics: false`; part of `ledgerCategories`. It is added non-destructively under the new flag `categories_ledger_ensured_v2` (v1 untouched).
- **`Transaction.exchangeId`:** optional, written only when set; `copyWith` and `isExchange` support it. Legacy JSON loads with it as null.

**Logic**
- `lib/services/exchange.dart` holds pure helpers: `buildExchange`, `impliedRate`, `formatRate`, `formatImpliedRate` (e.g. `1 € = 34,00 ₺`) and `exchangeSummary`.
- `TransactionService`:
  - `saveExchange` and `updateExchange`, each a single write that replaces both sides;
  - `getExchangePartner`;
  - `deleteTransaction` also removes the partner.
- Amounts are rounded with `roundAmount`. No rate is stored.

**UI**
- `lib/screens/exchange_screen.dart`, opened from the new drawer entry "Exchange":
  - From and To account, an `AmountField` per side, a read-only rate, date and note;
  - validation: the accounts must differ and have different currencies, and both amounts must be above 0.
- `lib/screens/transaction_editor.dart` routes edits of a paired side to the Exchange form.
- The detail screen shows "Exchanged 200,00 € → 6.800,00 ₺ (1 € = 34,00 ₺)".
- The list and recents delete confirms (button and swipe) mention the other side only when a partner exists.

**Unchanged:** CSV export (each account exports its own side). On import, a side comes back as a plain Exchange-category transaction, without the link.

**Checks**
- 10 tests in `test/exchange_test.dart`; `test/transaction_kinds_test.dart` was adjusted for the third ledger category. All 131 tests pass and analyze is clean.
- AGENTS.md and the cash-ledger README are updated (the Exchange, exchangeId and Exchange category terms; the Transaction and Category bullets; the Record exchange key command).

**Verification**
- Iteration 1 failed: the edit test proved neither the received-amount pre-fill nor the partner rewrite.
- Iteration 2 added both, made the delete confirm partner-aware, and passed.

**Notes**
- List and recents rows show the Exchange category with "Not counted"; the full summary sentence appears on the detail screen only.
- Exchange's drawer icon is the same as Currencies'. The owner may want a distinct one.

**Pending:** the owner's eye-check on the emulator.
