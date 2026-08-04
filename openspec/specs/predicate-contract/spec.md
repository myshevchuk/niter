# predicate-contract Specification

## Purpose

Defines what a *predicate* is in `elute`, and the obligations a predicate owes
its caller. Every other capability in this package either consumes predicates
(`boolean-composition`, `skip-boundary`) or produces them (`entry-predicates`),
so this contract is the shared vocabulary all of them are written against.

## Requirements

### Requirement: Predicates are nullary functions returning a boolean-ish value

A predicate SHALL be a function of zero arguments. It SHALL return non-nil when
the entry at point matches, and nil when it does not. Callers MUST NOT depend on
the non-nil value being `t` specifically — constructors are free to return any
non-nil value, and some return internal structure (for example a tail of the
tag list).

#### Scenario: Predicate is invoked without arguments

- **WHEN** any combinator or the boundary function invokes a predicate
- **THEN** it calls it via `funcall` with no arguments

#### Scenario: Truthy return is not necessarily `t`

- **WHEN** `elute-tag` matches a tag on the entry
- **THEN** it returns the non-nil tail of the tag list rather than the symbol `t`, and this is a valid match

### Requirement: Predicates are evaluated at point on a headline

A predicate SHALL be called with point at the beginning of a headline, which is
the position Org guarantees when it invokes `org-agenda-skip-function`. A
predicate MAY read buffer state relative to that position.

#### Scenario: Point is positioned by Org before evaluation

- **WHEN** Org calls the value of `org-agenda-skip-function` while scanning an agenda
- **THEN** point is at the beginning of the candidate headline, and every predicate in the composed tree observes that position

### Requirement: Predicates must not move point permanently

A predicate MUST NOT leave point at a different position than it found it. Any
predicate that navigates the buffer SHALL wrap that navigation in
`save-excursion`. This obligation is what makes composition safe: combinators
call predicates in sequence and each one must see the same starting position.

#### Scenario: Ancestry predicate restores point

- **WHEN** `elute-parent` or `elute-ancestor` walks up the outline to evaluate its inner predicate
- **THEN** point is back at the original headline after the predicate returns

#### Scenario: Sibling predicates in a conjunction all see the same point

- **WHEN** `elute-and` evaluates a navigating predicate followed by a point-sensitive one
- **THEN** the second predicate observes the original headline position, unaffected by the first

### Requirement: Constructors return predicates rather than results

Every public function in this package except the boundary function SHALL be a
*constructor*: calling it builds and returns a predicate closure, and performs
no buffer inspection at construction time. Buffer inspection happens only when
the returned closure is invoked.

#### Scenario: Constructor is safe to call outside a buffer

- **WHEN** `(elute-tag "urgent")` is evaluated with no Org buffer current
- **THEN** it returns a function without error, because no tag lookup has happened yet
