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

;; Elute entries that are TODO *and* not tagged :urgent:.
(setq org-agenda-skip-function
      '(elute
        (elute-and
         (elute-std 'todo '("TODO"))
         (elute-not (elute-tag "urgent")))))
```

Note the quote. Org consults `org-agenda-skip-function` once per candidate
headline — calling it if it holds a function, otherwise evaluating it as a
form. `elute` reports on the entry point is on, so the variable holds the
**unevaluated form**; giving it `(elute ...)` unquoted calls the boundary once,
wherever point happens to be, and stores that one answer. A function works too:

```elisp
(setq org-agenda-skip-function
      (lambda ()
        (elute (elute-and (elute-std 'todo '("TODO"))
                          (elute-not (elute-tag "urgent"))))))
```

### Combinators

| Function                 | Matches when …                        |
| ------------------------ | ------------------------------------- |
| `(elute-and &rest preds)`| every PRED matches                    |
| `(elute-or &rest preds)` | any PRED matches                      |
| `(elute-not pred)`       | PRED does not match                   |
| `(elute-none &rest preds)`| no PRED matches (NOR)                |

### Boundary

`(elute pred &optional scope)` evaluates PRED at the entry point is on and
returns Org's verdict for that entry: a position when PRED matches, `nil` when
it does not. SCOPE is `entry` (default) or `subtree`, and sets how far a match
skips.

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
