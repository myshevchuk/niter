# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- The usage example set `org-agenda-skip-function` to `(elute ...)` unquoted,
  which calls the boundary once at whatever position point holds and stores
  that single answer. Org evaluates the variable per candidate headline, so it
  takes the unevaluated form. The `elute` docstring and the README's boundary
  section described the return value the same wrong way.

## [0.1.0] - 2026-08-04

### Added

- Boolean combinators for building compound skip predicates: `elute-and`,
  `elute-or`, `elute-not`, and `elute-none`. Org's native skip contract
  composes under OR but not under AND or NOT; doing the logic in boolean space
  makes all three compose.
- `elute` — the boundary function handed to `org-agenda-skip-function`. Converts
  a predicate into Org's position-or-nil value, with `entry` scope by default and
  `subtree` scope on request.
- Entry predicates `elute-tag`, `elute-prop`, `elute-heading`, and
  `elute-scheduled`, plus the higher-order `elute-parent` and `elute-ancestor`
  for evaluating a predicate at an ancestor headline.
- `elute-std`, which bridges Org's built-in `org-agenda-skip-entry-if`
  conditions into the boolean layer so they can be negated and conjoined
  alongside the rest.
- Requires Emacs 27.1 or later.

[Unreleased]: https://github.com/myshevchuk/elute/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/myshevchuk/elute/releases/tag/v0.1.0
