# AlphaLife — project conventions

## `.todo.md` checkbox convention

Every section heading in `.todo.md` (`##` and `###`) must carry a `[ ]`
(not done) or `[x]` (done) checkbox, exactly like the individual list items
underneath it. A heading is only `[x]` once every item nested under it is
`[x]` — if any sub-item is still `[ ]`, the heading stays `[ ]` too.

When editing `.todo.md`:
- Adding a new heading? Give it a `[ ]` immediately.
- Finishing the last open item under a heading? Flip that heading to `[x]`
  in the same edit.
- Reopening/adding work under an already-`[x]` heading? Flip it back to
  `[ ]`.
