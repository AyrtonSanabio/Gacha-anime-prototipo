# Manga interactions - 2026-07-13

This pass is intentionally limited to Recruit, Inventory and Battle.

## Implemented

- Recruit rare results use a full-screen impact page with paper, halftone dots,
  ink speed lines and a delayed reveal of the character attributes.
- Recruit, Inventory and Battle use the `PAGETURN` scene transition.
- Inventory pagination enters from the right for the next page and from the
  left for the previous page.
- Existing `ui.revealCharacter` behavior remains unchanged for other callers;
  only Recruit passes `mangaSplash = true`.

## Intentionally unchanged

- Events: no double-page event layout was added in this pass.
- Sign In, Ranking and Friends: no scene or background changes were made here.

## Future ideas for the same scope

- Recruit: add a one-line chapter caption and a panel number to the rare splash.
- Inventory: show a small ink burst only when an item is selected or consumed.
- Battle: show a diagonal impact panel for critical hits and ultimates, while
  keeping the combat logic untouched.
