---
name: verify
description: Check a change to the portfolio site or DROP 01 actually works before calling it done. Use after any change under src/, drop-01/ or index.html.
---

From a fresh clone (Node 22):

```
npm ci && bash scripts/check.sh                                  # zine: lint, build, hard rules
cd drop-01 && npm ci && npm run build && bash scripts/check.sh   # DROP 01
```

The checks only catch what grep can see. `npm run build` stays quiet about runtime errors,
so also look at the page:

1. `npm run dev` (or `npm run preview` after a build) and open the section you changed.
2. Check it at 390px wide and at desktop width.
3. Run through the hard rules in CLAUDE.md that grep can't check (3, 5, 6, 7, 8, 9, 12).
   For rule 12, turn JavaScript off and confirm the content is still visible.
4. Try one thing that should fail, such as a missing image path or a long headline, and
   see that the page still reads.
