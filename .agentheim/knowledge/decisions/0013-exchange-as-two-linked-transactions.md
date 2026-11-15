---
id: ADR-0013
title: A cash exchange is two linked transactions, both amounts stored, rate derived, outside statistics
scope: cash-ledger
status: accepted
date: 2026-11-15
related_tasks: [cash-ledger-d55k2]
related_adrs: [ADR-0004, ADR-0007]
---

# ADR-0013: A cash exchange is two linked transactions, both amounts stored, rate derived, outside statistics

## Context

Abroad the owner swaps cash for cash (200 EUR for 6.800 TRY). Logging it as spending plus income distorts statistics; two top-ups lose the connection between the sides. ADR-0007 already models a transaction as a signed amount plus a category with a `countsInStatistics` flag, and ADR-0004 keeps all data in SharedPreferences JSON without schema migration.

## Decision

- An exchange is two ordinary transactions: money out (`expense`) in the from account in its currency, money in (`income`) in the to account in its currency. Both use a new built-in ledger category Exchange (`countsInStatistics: false`) and share a new optional `exchangeId`. `toJson` writes `exchangeId` only when set; JSON without it loads as a normal transaction (ADR-0004, tolerant `fromJson`).
- Only the two amounts are stored. There is no rate or fee field; the implied rate is computed for display (2 to 4 decimals) and never converts a balance.
- The Exchange category is added non-destructively under a new flag `categories_ledger_ensured_v2`; the v1 flag is not reused.
- The form requires different accounts with different currencies and both amounts above zero. A same-currency move (a transfer) is not modeled.
- Editing either side edits both through the Exchange form; deleting either side deletes both (`TransactionService.deleteTransaction` removes every transaction with the same `exchangeId`) after a confirm that says so. A side whose partner is missing behaves like an ordinary Exchange-category transaction.
- CSV export is unchanged (each account exports its own side); import does not restore the link.

## Consequences

- Balances move correctly in both currencies; spending, income, burn rate, spending mix and savings rate are unaffected.
- No new transaction type or schema migration; one optional JSON field.
- Rounding makes the shown rate approximate; the stored amounts are the truth.
- An imported exchange loses its link and can no longer be edited or deleted as a pair.
- Transfers between same-currency accounts remain unsupported until a separate task.
