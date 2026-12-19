---
id: cash-ledger-y6fbc
title: Autocomplete the transaction title from history when entering an expense
status: done
type: feature
context: cash-ledger
created: 2026-12-19
completed:
depends_on: [design-system-001-styleguide]
blocks: []
tags: []
related_adrs: []
related_research: []
prior_art: []
---

## Why
Not stated at capture.

## What
When entering a new transaction (an expense), the title field offers suggestions drawn from the
titles of earlier transactions in the same account. Choosing a suggestion fills in the title and
the category last used with that title.

Decisions (owner accepted the proposed defaults at refinement):
- **Scope:** only transactions of the account the expense is entered into. Other accounts are never suggested.
- **Matching:** case-insensitive, any part of the title. Most recently used first, then most frequent.
- **Choosing a suggestion:** fills the title and the category last used with that title. Leaves the amount untouched.
- **Excluded:** transactions in the built-in Top-up, Correction and Exchange categories never contribute suggestions.

## Acceptance criteria
- [x] Suggestions come only from transactions of the account being entered into; a transaction in another account never appears.
- [x] Matching is case-insensitive and matches any part of the title; a query with no matching history shows no suggestions and does not block free-text entry.
- [x] Suggestions are ordered most recently used first, with the more frequently used title first among titles of equal recency; each title appears at most once.
- [x] Choosing a suggestion sets the title to that suggestion and the category to the category last used with it; the amount field is unchanged.
- [x] Titles of transactions in the Top-up, Correction and Exchange categories are never suggested.
- [x] Unit tests cover matching, ordering and de-duplication; widget tests on the Add transaction screen cover account scoping, excluded categories and the fill-in on selection; all pass under `flutter test`.
- [ ] The suggestion list reads as native Material 3 in both light and dark theme. [human-eye]

## Notes
Captured via `quick-capture` on 2026-12-19 — raw, unrefined. Refined via `modeling` on 2026-12-19.
Depends on `design-system-001-styleguide` (styleguide gate, done) because this is a UI task.
