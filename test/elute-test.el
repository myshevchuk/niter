;;; elute-test.el --- Tests for elute  -*- lexical-binding: t; -*-

;; Copyright (C) 2026  Mykhailo Shevchuk

;; Author: Mykhailo Shevchuk <mail+dev@mshevchuk.com>
;; AI-Model: claude-opus-5
;; SPDX-License-Identifier: MIT

;; This file is not part of GNU Emacs.

;;; Commentary:
;; ERT suite for `elute'.  Test names mirror the capability specs under
;; `openspec/specs/': predicate-contract, boolean-composition, skip-boundary,
;; and entry-predicates.
;;
;; The combinators are pure and are exercised with plain lambdas, so the
;; boolean layer is tested without any Org fixture at all.  Everything that
;; touches a buffer goes through `elute-test--with-org'.

;;; Code:

(require 'ert)
(require 'calendar)
(require 'org)
(require 'elute)

;;;; Fixtures ----------------------------------------------------------------

(defmacro elute-test--with-org (content &rest body)
  "Evaluate BODY in a temporary Org buffer holding CONTENT, point at min."
  (declare (indent 1) (debug t))
  `(with-temp-buffer
     (insert ,content)
     (org-mode)
     (goto-char (point-min))
     ,@body))

(defun elute-test--goto (heading)
  "Move point to the beginning of the headline whose title is HEADING.
HEADING is compared against the title alone, so it excludes any TODO
keyword, priority cookie, and tags.  Signals if no such headline exists."
  (let (found)
    (save-excursion
      (goto-char (point-min))
      (while (and (not found)
                  (re-search-forward org-outline-regexp-bol nil t))
        (beginning-of-line)
        (if (equal heading (org-get-heading t t t t))
            (setq found (point))
          (end-of-line))))
    (goto-char (or found (error "No headline titled %S" heading)))))

(defun elute-test--date (offset)
  "Return an Org date stamp for today plus OFFSET days.
Computed from `org-today' rather than by adding seconds, so the result
does not drift across a daylight-saving transition."
  (let ((date (calendar-gregorian-from-absolute (+ (org-today) offset))))
    (format "<%04d-%02d-%02d>" (nth 2 date) (nth 0 date) (nth 1 date))))

(defconst elute-test--tree "\
* Top :work:
:PROPERTIES:
:CATEGORY: alpha
:END:
** Middle
*** Leaf
"
  "Three-level outline: an inheritable tag and property live on Top only.")

(defconst elute-test--scopes "\
* Parent
Parent body.
** Child
Child body.
* Next
"
  "Outline where entry end and subtree end are distinct positions.")

;;;; predicate-contract ------------------------------------------------------

(ert-deftest elute-test-constructors-return-functions ()
  "Every constructor yields a callable without inspecting any buffer."
  (dolist (pred (list (elute-tag "x")
                      (elute-prop "X")
                      (elute-heading "x")
                      (elute-scheduled 0)
                      (elute-std 'scheduled)
                      (elute-and)
                      (elute-or)
                      (elute-not (elute-tag "x"))
                      (elute-none)
                      (elute-parent (elute-tag "x"))
                      (elute-ancestor (elute-tag "x"))))
    (should (functionp pred))))

(ert-deftest elute-test-predicates-take-no-arguments ()
  "Predicates are nullary."
  (should (equal '(0 . 0) (func-arity (elute-tag "x")))))

(ert-deftest elute-test-truthy-return-need-not-be-t ()
  "A match may return a non-nil value that is not the symbol t."
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Top")
    (let ((result (funcall (elute-tag "work"))))
      (should result)
      (should-not (eq result t)))))

(ert-deftest elute-test-ancestry-predicates-restore-point ()
  "Navigating predicates leave point where they found it."
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (let ((origin (point)))
      (funcall (elute-parent (elute-tag "work" t)))
      (should (= origin (point)))
      ;; A full walk to the top of the outline, finding nothing.
      (funcall (elute-ancestor (elute-heading "nonexistent")))
      (should (= origin (point))))))

(ert-deftest elute-test-siblings-in-conjunction-see-same-point ()
  "A navigating predicate does not disturb the one that follows it."
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should (funcall (elute-and (elute-ancestor (elute-tag "work" t))
                                (elute-heading "Leaf"))))))

;;;; boolean-composition -----------------------------------------------------

(defun elute-test--yes () "Match." t)
(defun elute-test--no () "Fail to match." nil)

(ert-deftest elute-test-and-requires-every-predicate ()
  (should (funcall (elute-and #'elute-test--yes #'elute-test--yes)))
  (should-not (funcall (elute-and #'elute-test--yes #'elute-test--no)))
  (should-not (funcall (elute-and #'elute-test--no #'elute-test--yes))))

(ert-deftest elute-test-and-short-circuits ()
  "Predicates after the first failure are never invoked."
  (let (reached)
    (funcall (elute-and #'elute-test--no (lambda () (setq reached t))))
    (should-not reached)))

(ert-deftest elute-test-and-of-nothing-is-true ()
  (should (funcall (elute-and))))

(ert-deftest elute-test-or-requires-any-predicate ()
  (should (funcall (elute-or #'elute-test--no #'elute-test--yes)))
  (should (funcall (elute-or #'elute-test--yes #'elute-test--no)))
  (should-not (funcall (elute-or #'elute-test--no #'elute-test--no))))

(ert-deftest elute-test-or-short-circuits ()
  "Predicates after the first match are never invoked."
  (let (reached)
    (funcall (elute-or #'elute-test--yes (lambda () (setq reached t))))
    (should-not reached)))

(ert-deftest elute-test-or-of-nothing-is-false ()
  (should-not (funcall (elute-or))))

(ert-deftest elute-test-not-inverts ()
  (should (eq t (funcall (elute-not #'elute-test--no))))
  (should-not (funcall (elute-not #'elute-test--yes))))

(ert-deftest elute-test-not-returns-canonical-boolean ()
  "Negation yields t, not the negated inner value."
  (should (eq t (funcall (elute-not (lambda () nil))))))

(ert-deftest elute-test-none-matches-when-nothing-matches ()
  (should (funcall (elute-none #'elute-test--no #'elute-test--no)))
  (should-not (funcall (elute-none #'elute-test--no #'elute-test--yes)))
  (should-not (funcall (elute-none #'elute-test--yes #'elute-test--yes))))

(ert-deftest elute-test-none-of-nothing-is-true ()
  (should (funcall (elute-none))))

(ert-deftest elute-test-combinators-nest ()
  "A predicate tree evaluates as the boolean expression it mirrors."
  (should (funcall (elute-or (elute-not (elute-and #'elute-test--yes
                                                   #'elute-test--no))
                             #'elute-test--no)))
  (should-not (funcall (elute-or (elute-not (elute-and #'elute-test--yes
                                                       #'elute-test--yes))
                                 #'elute-test--no))))

;;;; skip-boundary -----------------------------------------------------------

(ert-deftest elute-test-boundary-keeps-non-matching-entry ()
  "A predicate that does not match yields nil, meaning \"keep\"."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (should-not (elute #'elute-test--no))))

(ert-deftest elute-test-boundary-entry-scope ()
  "Entry scope stops at the end of the entry, before any child."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (should (= (org-entry-end-position) (elute #'elute-test--yes)))))

(ert-deftest elute-test-boundary-subtree-scope ()
  "Subtree scope runs past all descendants."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (should (= (save-excursion (org-end-of-subtree t) (point))
               (elute #'elute-test--yes 'subtree)))))

(ert-deftest elute-test-boundary-scopes-differ ()
  "The two scopes are genuinely distinct on an entry that has children."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (should (< (elute #'elute-test--yes)
               (elute #'elute-test--yes 'subtree)))))

(ert-deftest elute-test-boundary-unrecognised-scope-means-entry ()
  "Only the symbol `subtree' selects subtree scope; anything else is entry."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (let ((entry-end (org-entry-end-position)))
      (should (= entry-end (elute #'elute-test--yes 'entry)))
      (should (= entry-end (elute #'elute-test--yes 'bogus)))
      (should (= entry-end (elute #'elute-test--yes nil))))))

(ert-deftest elute-test-boundary-preserves-point ()
  "Computing a subtree position does not leave point moved."
  (elute-test--with-org elute-test--scopes
    (elute-test--goto "Parent")
    (let ((origin (point)))
      (elute #'elute-test--yes 'subtree)
      (should (= origin (point))))))

;;;; entry-predicates: std bridge --------------------------------------------

(ert-deftest elute-test-std-wraps-builtin-conditions ()
  (elute-test--with-org "* TODO Alpha\nSCHEDULED: <2030-01-01>\n"
    (elute-test--goto "Alpha")
    (should (funcall (elute-std 'todo '("TODO"))))
    (should (funcall (elute-std 'scheduled)))
    (should-not (funcall (elute-std 'notscheduled)))))

(ert-deftest elute-test-std-coerces-position-to-boolean ()
  "The bridge returns t, not the position the Org function hands back."
  (elute-test--with-org "* TODO Alpha\nSCHEDULED: <2030-01-01>\n"
    (elute-test--goto "Alpha")
    (should (eq t (funcall (elute-std 'scheduled))))))

(ert-deftest elute-test-std-composes-under-negation ()
  "The composition Org's native position contract cannot express."
  (elute-test--with-org "* TODO Alpha\nSCHEDULED: <2030-01-01>\n* TODO Beta\n"
    (elute-test--goto "Alpha")
    (should-not (funcall (elute-not (elute-std 'scheduled))))
    (elute-test--goto "Beta")
    (should (funcall (elute-not (elute-std 'scheduled))))))

;;;; entry-predicates: tags ---------------------------------------------------

(ert-deftest elute-test-tag-honours-inheritance ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should (funcall (elute-tag "work")))))

(ert-deftest elute-test-tag-local-ignores-inheritance ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should-not (funcall (elute-tag "work" t)))
    (elute-test--goto "Top")
    (should (funcall (elute-tag "work" t)))))

(ert-deftest elute-test-tag-absent ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should-not (funcall (elute-tag "urgent")))))

;;;; entry-predicates: properties ---------------------------------------------

(ert-deftest elute-test-prop-presence ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Top")
    (should (funcall (elute-prop "CATEGORY")))
    (should-not (funcall (elute-prop "NOSUCHPROP")))))

(ert-deftest elute-test-prop-value-matching ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Top")
    (should (funcall (elute-prop "CATEGORY" "alpha")))
    (should-not (funcall (elute-prop "CATEGORY" "beta")))))

(ert-deftest elute-test-prop-is-inherited ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should (funcall (elute-prop "CATEGORY" "alpha")))))

;;;; entry-predicates: headline text ------------------------------------------

(ert-deftest elute-test-heading-matches-title-text ()
  (elute-test--with-org "* TODO [#A] Write the report :work:\n"
    (elute-test--goto "Write the report")
    (should (funcall (elute-heading "Write")))
    (should (funcall (elute-heading "\\`Write the report\\'")))))

(ert-deftest elute-test-heading-excludes-todo-priority-and-tags ()
  "The regexp sees only the human-written title."
  (elute-test--with-org "* TODO [#A] Write the report :work:\n"
    (elute-test--goto "Write the report")
    (should-not (funcall (elute-heading "TODO")))
    (should-not (funcall (elute-heading "#A")))
    (should-not (funcall (elute-heading "work")))))

;;;; entry-predicates: scheduled ----------------------------------------------

(ert-deftest elute-test-scheduled-in-the-past ()
  (elute-test--with-org (format "* Task\nSCHEDULED: %s\n"
                                (elute-test--date -1))
    (elute-test--goto "Task")
    (should (funcall (elute-scheduled 0)))))

(ert-deftest elute-test-scheduled-threshold-is-strict ()
  "An entry scheduled today is not before today."
  (elute-test--with-org (format "* Task\nSCHEDULED: %s\n"
                                (elute-test--date 0))
    (elute-test--goto "Task")
    (should-not (funcall (elute-scheduled 0)))
    (should (funcall (elute-scheduled 1)))))

(ert-deftest elute-test-scheduled-accepts-negative-days ()
  "Negative DAYS moves the threshold earlier than today."
  (elute-test--with-org (format "* Task\nSCHEDULED: %s\n"
                                (elute-test--date -3))
    (elute-test--goto "Task")
    ;; Scheduled three days ago, so it precedes the threshold at -2 ...
    (should (funcall (elute-scheduled -2)))
    ;; ... but not the one at -3, where the comparison is strict.
    (should-not (funcall (elute-scheduled -3)))
    (should-not (funcall (elute-scheduled -4)))))

(ert-deftest elute-test-scheduled-in-the-future ()
  (elute-test--with-org (format "* Task\nSCHEDULED: %s\n"
                                (elute-test--date 1))
    (elute-test--goto "Task")
    (should-not (funcall (elute-scheduled 0)))))

(ert-deftest elute-test-scheduled-absent ()
  (elute-test--with-org "* Task\n"
    (elute-test--goto "Task")
    (should-not (funcall (elute-scheduled 0)))
    (should-not (funcall (elute-scheduled 365)))))

;;;; entry-predicates: ancestry -----------------------------------------------

(ert-deftest elute-test-parent-consults-direct-parent-only ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should (funcall (elute-parent (elute-heading "Middle"))))
    ;; Top carries the tag, but Top is the grandparent here.
    (should-not (funcall (elute-parent (elute-tag "work" t))))))

(ert-deftest elute-test-parent-at-top-level ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Top")
    (should-not (funcall (elute-parent (elute-heading "."))))))

(ert-deftest elute-test-ancestor-finds-distant-match ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should (funcall (elute-ancestor (elute-tag "work" t))))
    (should (funcall (elute-ancestor (elute-heading "Top"))))))

(ert-deftest elute-test-ancestor-without-match ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Leaf")
    (should-not (funcall (elute-ancestor (elute-heading "nonexistent"))))))

(ert-deftest elute-test-ancestor-at-top-level ()
  (elute-test--with-org elute-test--tree
    (elute-test--goto "Top")
    (should-not (funcall (elute-ancestor (elute-heading "."))))))

;;;; Integration --------------------------------------------------------------

(ert-deftest elute-test-readme-example ()
  "The composed filter from the README behaves as documented.
Skip entries that are TODO and not tagged :urgent:."
  (let ((skip (lambda ()
                (elute (elute-and (elute-std 'todo '("TODO"))
                                  (elute-not (elute-tag "urgent")))))))
    (elute-test--with-org "\
* TODO Mundane
* TODO Pressing :urgent:
* DONE Finished
"
      (elute-test--goto "Mundane")
      (should (funcall skip))
      (elute-test--goto "Pressing")
      (should-not (funcall skip))
      (elute-test--goto "Finished")
      (should-not (funcall skip)))))

(provide 'elute-test)
;;; elute-test.el ends here
