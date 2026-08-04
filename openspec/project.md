# elute — Project Context

> **Canonical project context.** Architecture, conventions, and invariants for
> the package. The living specs are `openspec/specs/`; the behavioural contract
> they describe is implemented entirely in `elute.el`.

## What this is

`elute` is a single-file Emacs Lisp package that builds
`org-agenda-skip-function` values out of composable boolean predicates.

Org's native skip contract is *position-or-nil*: returning a buffer position
means "skip forward to here", returning nil means "keep this entry". That
contract composes under OR — two skip functions can be chained — but not under
AND or NOT, because there is no way to combine two positions conjunctively or to
negate one. `elute` sidesteps this by doing all logic in boolean space, where
all three operators compose freely, and converting to the position contract
exactly once, in the boundary function `elute`.

The name is chromatographic: entries pass through a column of predicates, and
what is not retained elutes into the agenda.

## Language and toolchain

- **Language**: Emacs Lisp, `lexical-binding: t`
- **Minimum Emacs**: 27.1 (declared in `Package-Requires`)
- **Runtime dependencies**: `cl-lib`, `org`, `org-agenda` — all bundled with Emacs
- **Developed against**: Emacs 30.2, Org 9.7.11
- **Test framework**: ERT (bundled)
- **Build tool**: `make` — no Cask, Eldev, or package-lint config is checked in
- **No CI pipeline** is checked in (no `.github/`)

## Commands

```bash
make test      # run the ERT suite in batch
make compile   # byte-compile, surfacing warnings
make clean     # remove .elc artifacts
```

## Repository layout

```
elute.el                    # the entire package
test/elute-test.el          # ERT suite
Makefile                    # test / compile / clean
openspec/
  project.md                # this file
  specs/                    # living specs, back-filled as-built
    predicate-contract/     # what a predicate is and owes its caller
    boolean-composition/    # elute-and / -or / -not / -none
    skip-boundary/          # elute — boolean space -> position space
    entry-predicates/       # leaf predicates + std bridge + ancestry
  changes/archive/          # completed change proposals
README.md, LICENSE, .gitignore
```

## Architecture

Three layers, and the whole design rests on keeping them separate:

1. **Leaf predicates** (`elute-tag`, `elute-prop`, `elute-heading`,
   `elute-scheduled`, `elute-std`) — inspect the entry at point, return
   boolean.
2. **Combinators** (`elute-and`, `elute-or`, `elute-not`, `elute-none`) plus the
   higher-order relocators (`elute-parent`, `elute-ancestor`) — take predicates,
   return predicates. Pure boolean algebra; no position reasoning.
3. **Boundary** (`elute`) — the single function that knows about buffer
   positions. Converts a predicate into Org's position-or-nil value.

Every public function except `elute` is a *constructor*: it returns a closure
and performs no buffer inspection until that closure is invoked.

## Conventions found in the code

- Single namespace prefix `elute-`, with the boundary function taking the bare
  name `elute` so composition reads `(elute (elute-and ...))`.
- Section headers use the `;;;; Name ---...` form, padded to column 78.
- Docstrings state the contract only — no rationale, no comparisons to previous
  implementations, no editorialising. Design rationale lives in the Commentary
  or in comments at the point of decision.
- Argument names appear in docstrings in UPPERCASE, per Emacs convention.
- The Commentary carries the CONTRACT block that `predicate-contract`
  formalises.

## Hard rules (things the code relies on)

- **Predicates must not move point permanently.** Any navigation goes inside
  `save-excursion`. Combinators call predicates in sequence, and each must
  observe the same starting position; a leaked point silently corrupts every
  sibling predicate in the tree.
- **The boolean layer never sees a buffer position.** `elute-std` exists
  precisely to coerce Org's position-returning `org-agenda-skip-entry-if` into
  `t`/nil before it enters composition.
- **Position computation mirrors `org-agenda-skip-if` exactly** — entry scope
  uses `org-entry-end-position`, subtree scope uses `org-end-of-subtree`. This
  is what makes `elute` a drop-in for the built-in facility.
- **Scope is `subtree` only when `eq` to that symbol**; every other value,
  including nil and `entry`, selects entry scope.

## Unknowns / things not determined from the code

- **`org-agenda-skip-entry-if` outside an agenda**: `elute-std` delegates to it,
  and it happens to work in a plain Org buffer (the suite relies on this), but
  Org does not document that as a supported calling context.
- **MELPA/NonGNU ELPA submission**: no recipe exists; the package is
  distribution-less so far.
- **CI**: none checked in. The TDD and conventional-commit rules are enforced by
  convention and by local hooks only.
