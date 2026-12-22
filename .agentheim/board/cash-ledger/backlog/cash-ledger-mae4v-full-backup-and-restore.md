---
id: cash-ledger-mae4v
title: Full backup and restore of all accounts, transactions, categories and currencies to a file
status: backlog
type: feature
context: cash-ledger
created: 2026-12-22
completed:
depends_on: []
blocks: []
tags: [captured]
related_adrs: []
related_research: []
prior_art: []
---

## Why
Founding requirement: the data must never be locked in. The CSV export loses exchange links and correction metadata, so it is not a full safety net.

## What
A full JSON backup of everything the app stores (accounts, transactions, categories, custom currencies), saved and restored through the system save and file dialogs, so the app needs no storage permission.

## Acceptance criteria
- [ ] To be defined during refinement.

## Notes
Captured via `quick-capture` on 2026-12-22 — raw, unrefined. Needs a `modeling` refine pass before
it can be promoted. Idea came from the ideation pass; not yet discussed in detail.
