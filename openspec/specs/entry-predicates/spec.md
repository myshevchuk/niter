# entry-predicates Specification

## Purpose

The leaf predicates: constructors that inspect the Org entry at point, plus the
bridge that lets Org's own built-in skip vocabulary participate in the boolean
layer, plus the two higher-order predicates that relocate evaluation to an
ancestor headline.

## Requirements

### Requirement: Bridge to built-in skip conditions

`elute-std` SHALL accept the same condition arguments as
`org-agenda-skip-entry-if` and return a predicate that matches when those
conditions hold. The result SHALL be coerced to `t` or nil, discarding the
position that the underlying Org function returns, so that the value obeys
`predicate-contract` and can be negated or conjoined.

#### Scenario: Built-in condition participates in boolean composition

- **WHEN** `(elute-not (elute-std 'scheduled))` is built and invoked on an entry carrying a SCHEDULED timestamp
- **THEN** it returns nil, because the inner predicate matched — a composition Org's native position contract cannot express

#### Scenario: Position return value is coerced to a boolean

- **WHEN** the wrapped condition matches and `org-agenda-skip-entry-if` returns a buffer position
- **THEN** `elute-std` returns `t` rather than that position

### Requirement: Tag membership with inheritance control

`elute-tag` SHALL match when the entry carries the given tag. By default it
SHALL honour Org's tag inheritance, so a tag on an ancestor counts. When the
optional LOCAL argument is non-nil it SHALL consider only tags written on the
entry itself.

#### Scenario: Inherited tag matches by default

- **WHEN** an ancestor headline is tagged `:work:` and the entry itself is untagged
- **THEN** `(elute-tag "work")` matches at the entry

#### Scenario: Local-only lookup ignores inheritance

- **WHEN** an ancestor headline is tagged `:work:` and the entry itself is untagged
- **THEN** `(elute-tag "work" t)` does not match at the entry

#### Scenario: Absent tag does not match

- **WHEN** neither the entry nor any ancestor carries the tag
- **THEN** the predicate returns nil

### Requirement: Property presence and value matching

`elute-prop` SHALL match when the given property is set on the entry, counting
inherited values. When the optional VALUE argument is supplied, the predicate
SHALL match only when the property's value is `string=` to it.

#### Scenario: Property presence

- **WHEN** the entry has the property set to any value and no VALUE argument was given
- **THEN** the predicate matches

#### Scenario: Property value matches

- **WHEN** the entry's property value equals the supplied VALUE
- **THEN** the predicate matches

#### Scenario: Property value differs

- **WHEN** the entry's property is set but its value differs from the supplied VALUE
- **THEN** the predicate returns nil

#### Scenario: Property is unset

- **WHEN** neither the entry nor any ancestor sets the property
- **THEN** the predicate returns nil

### Requirement: Headline text matching against a regexp

`elute-heading` SHALL match when the entry's headline text matches the given
regexp. The text tested SHALL exclude the TODO keyword, the priority cookie, and
the tags, so the regexp sees only the human-written title.

#### Scenario: Title text matches

- **WHEN** the headline is `* TODO [#A] Write the report :work:` and the regexp is `"Write"`
- **THEN** the predicate matches

#### Scenario: TODO keyword is not part of the tested text

- **WHEN** the headline is `* TODO [#A] Write the report :work:` and the regexp is `"TODO"`
- **THEN** the predicate returns nil, because the keyword is stripped before matching

#### Scenario: Tags are not part of the tested text

- **WHEN** the headline is `* TODO [#A] Write the report :work:` and the regexp is `"work"`
- **THEN** the predicate returns nil, because the tags are stripped before matching

### Requirement: Scheduled-date threshold

`elute-scheduled` SHALL match when the entry carries a SCHEDULED timestamp whose
date falls strictly before today plus DAYS. DAYS is an integer and MAY be
negative. An entry with no SCHEDULED timestamp SHALL NOT match.

#### Scenario: Scheduled in the past

- **WHEN** the entry is scheduled yesterday and DAYS is 0
- **THEN** the predicate matches

#### Scenario: Threshold is strict

- **WHEN** the entry is scheduled today and DAYS is 0
- **THEN** the predicate returns nil, because the comparison is strictly less-than

#### Scenario: Threshold moved forward

- **WHEN** the entry is scheduled today and DAYS is 1
- **THEN** the predicate matches

#### Scenario: No scheduled timestamp

- **WHEN** the entry has no SCHEDULED timestamp
- **THEN** the predicate returns nil regardless of DAYS

### Requirement: Evaluation at the direct parent

`elute-parent` SHALL accept a predicate and return a predicate that evaluates it
with point at the entry's direct parent headline. At a top-level headline, which
has no parent, it SHALL return nil without evaluating the inner predicate.

#### Scenario: Parent satisfies the inner predicate

- **WHEN** the direct parent is tagged `:work:` and the inner predicate is `(elute-tag "work" t)`
- **THEN** the predicate matches at the child

#### Scenario: Only the direct parent is consulted

- **WHEN** a grandparent satisfies the inner predicate but the direct parent does not
- **THEN** the predicate returns nil

#### Scenario: Top-level headline has no parent

- **WHEN** the predicate is invoked at a top-level headline
- **THEN** it returns nil

### Requirement: Evaluation at any ancestor

`elute-ancestor` SHALL accept a predicate and return a predicate that matches
when any ancestor headline satisfies it. The walk SHALL stop at the first
ancestor that matches.

#### Scenario: Distant ancestor matches

- **WHEN** a grandparent satisfies the inner predicate and the direct parent does not
- **THEN** the predicate matches

#### Scenario: No ancestor matches

- **WHEN** no ancestor satisfies the inner predicate
- **THEN** the predicate returns nil

#### Scenario: Top-level headline has no ancestors

- **WHEN** the predicate is invoked at a top-level headline
- **THEN** it returns nil

### Requirement: Ancestry predicates restore point

`elute-parent` and `elute-ancestor` SHALL leave point where they found it, per
`predicate-contract`, despite navigating the outline during evaluation.

#### Scenario: Point is restored after an ancestor walk

- **WHEN** `elute-ancestor` walks to the top of the outline without finding a match
- **THEN** point is back at the original headline
