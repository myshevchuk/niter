# boolean-composition Specification

## Purpose

Provides the combinators that build compound predicates out of simpler ones.
This is the capability that motivates the package: Org's native skip contract
(position-or-nil) composes under OR but not under AND or NOT, so `elute` does
all logic in boolean space where all three compose, and converts exactly once at
the boundary.

## Requirements

### Requirement: Conjunction over predicates

`elute-and` SHALL accept any number of predicates and return a predicate that
matches when every argument predicate matches. Evaluation SHALL short-circuit:
once a predicate returns nil, no later predicate is evaluated.

#### Scenario: All predicates match

- **WHEN** the returned predicate is invoked and every argument predicate returns non-nil
- **THEN** it returns non-nil

#### Scenario: One predicate fails

- **WHEN** the returned predicate is invoked and any argument predicate returns nil
- **THEN** it returns nil

#### Scenario: Evaluation short-circuits on the first failure

- **WHEN** the first of two predicates returns nil
- **THEN** the second predicate is never invoked

#### Scenario: Empty conjunction is vacuously true

- **WHEN** `elute-and` is called with no predicates and the result is invoked
- **THEN** it returns non-nil

### Requirement: Disjunction over predicates

`elute-or` SHALL accept any number of predicates and return a predicate that
matches when at least one argument predicate matches. Evaluation SHALL
short-circuit on the first match.

#### Scenario: One predicate matches

- **WHEN** the returned predicate is invoked and any argument predicate returns non-nil
- **THEN** it returns non-nil

#### Scenario: No predicate matches

- **WHEN** the returned predicate is invoked and every argument predicate returns nil
- **THEN** it returns nil

#### Scenario: Evaluation short-circuits on the first match

- **WHEN** the first of two predicates returns non-nil
- **THEN** the second predicate is never invoked

#### Scenario: Empty disjunction is vacuously false

- **WHEN** `elute-or` is called with no predicates and the result is invoked
- **THEN** it returns nil

### Requirement: Negation of a predicate

`elute-not` SHALL accept exactly one predicate and return a predicate that
matches when the argument predicate does not. The returned value SHALL be the
canonical boolean `t` or nil, not the negated inner value.

#### Scenario: Inner predicate fails

- **WHEN** the inner predicate returns nil
- **THEN** the negation returns `t`

#### Scenario: Inner predicate matches

- **WHEN** the inner predicate returns any non-nil value
- **THEN** the negation returns nil

### Requirement: Joint negation over predicates

`elute-none` SHALL accept any number of predicates and return a predicate that
matches when no argument predicate matches (NOR).

#### Scenario: No predicate matches

- **WHEN** the returned predicate is invoked and every argument predicate returns nil
- **THEN** it returns non-nil

#### Scenario: Some predicate matches

- **WHEN** the returned predicate is invoked and at least one argument predicate returns non-nil
- **THEN** it returns nil

#### Scenario: Empty joint negation is vacuously true

- **WHEN** `elute-none` is called with no predicates and the result is invoked
- **THEN** it returns non-nil

### Requirement: Combinators nest to arbitrary depth

Combinators SHALL nest to arbitrary depth without special cases, because each
one both accepts and returns predicates conforming to `predicate-contract`. No
position-space reasoning occurs at any intermediate level of a predicate tree.

#### Scenario: Nested conjunction inside a negation inside a disjunction

- **WHEN** a predicate tree such as `(elute-or (elute-not (elute-and p q)) r)` is built and invoked
- **THEN** it evaluates as the corresponding boolean expression over the leaf predicates
