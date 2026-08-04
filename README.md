# elute

Composable predicates for `org-agenda-skip-function`.

A predicate names what to elute: matching entries are washed out of the agenda,
and everything else stays.

Org's skip contract is *position-or-nil* (a position means "skip to here",
`nil` means "keep"). That composes under OR but not under AND or NOT. `elute`
does all logic in **boolean space** — predicates return `t`/`nil` — and
translates to the position contract exactly once, at the boundary (`elute`).

## Contract

A **predicate** is a nullary function, called with point at the beginning of a
headline (as org does for skip functions), returning non-nil when the entry
*matches*. Predicates must not move point permanently — wrap any navigation in
`save-excursion`.

## Usage

```elisp
(require 'elute)

;; Skip entries that are TODO *and* not tagged :urgent:.
(setq org-agenda-skip-function
      (elute
       (elute-and
        (elute-std 'todo '("TODO"))
        (elute-not (elute-tag "urgent")))))
```

### Combinators

| Function                 | Matches when …                        |
| ------------------------ | ------------------------------------- |
| `(elute-and &rest preds)`| every PRED matches                    |
| `(elute-or &rest preds)` | any PRED matches                      |
| `(elute-not pred)`       | PRED does not match                   |
| `(elute-none &rest preds)`| no PRED matches (NOR)                |

### Boundary

`(elute pred &optional scope)` returns the value you hand to
`org-agenda-skip-function`. SCOPE is `entry` (default) or `subtree`.

### Built-in conditions and introspection

- `(elute-std &rest conditions)` — wrap standard `org-agenda-skip-entry-if`
  conditions inside the boolean layer.
- `(elute-tag tag &optional local)` — entry carries TAG.
- `(elute-prop property &optional value)` — PROPERTY is set (to VALUE).
- `(elute-heading regexp)` — headline text matches REGEXP.
- `(elute-scheduled days)` — SCHEDULED falls before today + DAYS.
- `(elute-parent pred)` — the direct parent satisfies PRED.
- `(elute-ancestor pred)` — any ancestor satisfies PRED.

## License

[MIT](LICENSE) © Mykhailo Shevchuk.
