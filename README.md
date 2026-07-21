# niter

Composable predicates for `org-agenda-skip-function`.

Org's skip contract is *position-or-nil* (a position means "skip to here",
`nil` means "keep"). That composes under OR but not under AND or NOT. `niter`
does all logic in **boolean space** — predicates return `t`/`nil` — and
translates to the position contract exactly once, at the boundary
(`niter-skip`).

## Contract

A **predicate** is a nullary function, called with point at the beginning of a
headline (as org does for skip functions), returning non-nil when the entry
*matches*. Predicates must not move point permanently — wrap any navigation in
`save-excursion`.

## Usage

```elisp
(require 'niter)

;; Skip entries that are TODO *and* not tagged :urgent:.
(setq org-agenda-skip-function
      (niter-skip
       (niter-and
        (niter-std 'todo '("TODO"))
        (niter-not (niter-tag "urgent")))))
```

### Combinators

| Function                 | Matches when …                        |
| ------------------------ | ------------------------------------- |
| `(niter-and &rest preds)`| every PRED matches                    |
| `(niter-or &rest preds)` | any PRED matches                      |
| `(niter-not pred)`       | PRED does not match                   |
| `(niter-none &rest preds)`| no PRED matches (NOR)                |

### Boundary

`(niter-skip pred &optional scope)` returns the value you hand to
`org-agenda-skip-function`. SCOPE is `entry` (default) or `subtree`.

### Built-in conditions and introspection

- `(niter-std &rest conditions)` — wrap standard `org-agenda-skip-entry-if`
  conditions inside the boolean layer.
- `(niter-tag tag &optional local)` — entry carries TAG.
- `(niter-prop property &optional value)` — PROPERTY is set (to VALUE).
- `(niter-heading regexp)` — headline text matches REGEXP.
- `(niter-scheduled days)` — SCHEDULED falls before today + DAYS.
- `(niter-parent pred)` — the direct parent satisfies PRED.
- `(niter-ancestor pred)` — any ancestor satisfies PRED.

## License

[MIT](LICENSE) © Mykhailo Shevchuk.
