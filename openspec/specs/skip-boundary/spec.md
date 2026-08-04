# skip-boundary Specification

## Purpose

Converts a predicate (boolean space) into the value Org's
`org-agenda-skip-function` expects (position-or-nil space). This is the single
point of translation in the package, and the reason the boolean layer can stay
free of position reasoning.

## Requirements

### Requirement: The boundary function is named `elute`

The conversion function SHALL be named `elute` — the bare package name, with no
suffix — so that a composed filter reads as `(elute (elute-and ...))`. It SHALL
accept a predicate and an optional scope, giving it an arity of one-to-two
arguments.

#### Scenario: Composed filter is assigned to the Org variable

- **WHEN** the user evaluates `(setq org-agenda-skip-function (elute (elute-and (elute-std 'todo '("TODO")) (elute-not (elute-tag "urgent")))))`
- **THEN** `org-agenda-skip-function` holds a value Org can call during an agenda scan

### Requirement: Non-matching entries are kept

`elute` SHALL return nil when the predicate does not match. Under Org's skip
contract nil means "keep this entry", so a non-matching entry appears in the
agenda.

#### Scenario: Predicate returns nil

- **WHEN** `elute` is invoked with a predicate that returns nil
- **THEN** it returns nil and the entry is retained by Org

### Requirement: Matching entries yield a skip position

`elute` SHALL return a buffer position when the predicate matches. The position
SHALL be computed identically to `org-agenda-skip-if`, so that skip behaviour is
indistinguishable from Org's built-in facility.

#### Scenario: Default scope skips to the end of the entry

- **WHEN** the predicate matches and no scope argument is supplied
- **THEN** `elute` returns `(org-entry-end-position)`

#### Scenario: Subtree scope skips past all descendants

- **WHEN** the predicate matches and the scope argument is the symbol `subtree`
- **THEN** `elute` returns the position of the end of the subtree, as computed by `org-end-of-subtree`

### Requirement: Scope defaults to entry for any non-subtree value

The scope argument SHALL be treated as `subtree` only when it is `eq` to the
symbol `subtree`. Every other value — nil, the symbol `entry`, or an
unrecognised value — SHALL select entry scope.

#### Scenario: Explicit entry scope

- **WHEN** the scope argument is the symbol `entry`
- **THEN** `elute` returns the entry end position

#### Scenario: Unrecognised scope is not an error

- **WHEN** the scope argument is a value the function does not recognise
- **THEN** `elute` returns the entry end position rather than signalling

### Requirement: The boundary does not disturb point

Computing a subtree position requires navigation, which SHALL be wrapped so that
`elute` leaves point where it found it. Org relies on point being stable across
the skip-function call.

#### Scenario: Point survives a subtree-scoped skip

- **WHEN** `elute` returns a subtree end position for a matching entry
- **THEN** point is still at the beginning of the headline afterwards
