;;; elute.el --- Composable predicates for org-agenda-skip-function  -*- lexical-binding: t; -*-

;; Copyright (C) 2026  Mykhailo Shevchuk

;; Author: Mykhailo Shevchuk <mail+dev@mshevchuk.com>
;; Maintainer: Mykhailo Shevchuk <mail+dev@mshevchuk.com>
;; Created: 2026-07-21
;; AI-Model: Claude Opus 4.8, claude-opus-5
;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: convenience, outlines
;; URL: https://github.com/myshevchuk/elute
;; SPDX-License-Identifier: MIT

;; This file is not part of GNU Emacs.

;; Permission is hereby granted, free of charge, to any person obtaining a
;; copy of this software and associated documentation files (the "Software"),
;; to deal in the Software without restriction, including without limitation
;; the rights to use, copy, modify, merge, publish, distribute, sublicense,
;; and/or sell copies of the Software, and to permit persons to whom the
;; Software is furnished to do so, subject to the following conditions:
;;
;; The above copyright notice and this permission notice shall be included in
;; all copies or substantial portions of the Software.
;;
;; THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
;; IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
;; FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.  IN NO EVENT SHALL
;; THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
;; LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
;; FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
;; DEALINGS IN THE SOFTWARE.

;;; Commentary:
;; A small framework for building `org-agenda-skip-function' values out of
;; composable BOOLEAN predicates.
;;
;; A predicate names what to elute: matching entries are washed out of the
;; agenda, and everything else stays.
;;
;; Core idea: org's skip contract is position-or-nil (a position means
;; "skip to here", nil means "keep").  That composes under OR but not under
;; AND or NOT.  So we do all logic in boolean space -- predicates return
;; t/nil -- and translate to the position contract exactly once, at the
;; boundary (`elute').
;;
;; CONTRACT: a PREDICATE is a nullary function, called with point at the
;; beginning of a headline (as org does for skip functions), returning
;; non-nil when the entry MATCHES.  Predicates must not move point
;; permanently -- wrap any navigation in `save-excursion'.
;;
;; Org consults `org-agenda-skip-function' once per candidate headline,
;; calling it if it holds a function and evaluating it as a form otherwise.
;; `elute' reports on the entry point is on, so the variable takes the
;; unevaluated form:
;;
;;   (setq org-agenda-skip-function
;;         '(elute (elute-and (elute-std 'todo '("TODO"))
;;                            (elute-not (elute-tag "urgent")))))
;;
;; Unquoted, that calls the boundary once, wherever point stands, and stores
;; the single answer it produced.

;;; Code:

(require 'cl-lib)
(require 'org)
(require 'org-agenda)

;;;; Combinators -------------------------------------------------------------

(defun elute-and (&rest preds)
  "Match when every PRED matches."
  (lambda () (cl-every #'funcall preds)))

(defun elute-or (&rest preds)
  "Match when any PRED matches."
  (lambda () (cl-some #'funcall preds)))

(defun elute-not (pred)
  "Match when PRED does not match."
  (lambda () (not (funcall pred))))

(defun elute-none (&rest preds)
  "Match when no PRED matches (NOR)."
  (lambda () (cl-notany #'funcall preds)))

;;;; Boundary: predicate -> skip function ------------------------------------

(defun elute (pred &optional scope)
  "Return a skip position when PRED matches, else nil.
PRED is evaluated at the entry point is on, and the result is that
entry's verdict under org's position-or-nil skip contract.
SCOPE is `entry' (default) or `subtree', controlling how far to skip.
The position computation mirrors `org-agenda-skip-if' exactly."
  (when (funcall pred)
    (if (eq scope 'subtree)
        (save-excursion (org-end-of-subtree t) (point))
      (org-entry-end-position))))

;;;; Built-in conditions as predicates ---------------------------------------

(defun elute-std (&rest conditions)
  "Boolean predicate wrapping standard `org-agenda-skip-entry-if' CONDITIONS.
Lets you reuse the built-in vocabulary inside the boolean layer, e.g.
  (elute-std \\='todo \\='(\"TODO\"))
  (elute-std \\='scheduled)
  (elute-std \\='regexp \":noagenda:\")"
  (lambda () (and (apply #'org-agenda-skip-entry-if conditions) t)))

;;;; Introspection predicates ------------------------------------------------

(defun elute-tag (tag &optional local)
  "Match when the entry carries TAG.  With LOCAL non-nil, ignore inheritance."
  (lambda () (member tag (org-get-tags nil local))))

(defun elute-prop (property &optional value)
  "Match when PROPERTY is set (to VALUE, if given).  Inherited values count."
  (lambda ()
    (let ((v (org-entry-get (point) property t)))
      (and v (or (null value) (string= v value))))))

(defun elute-heading (regexp)
  "Match when the headline text (no tags/todo/priority) matches REGEXP."
  (lambda ()
    (let ((h (org-get-heading t t t t)))
      (and h (string-match-p regexp h)))))

(defun elute-scheduled (days)
  "Match when SCHEDULED falls before today + DAYS (an integer, may be negative)."
  (lambda ()
    (let ((s (org-entry-get (point) "SCHEDULED")))
      (and s (< (org-time-string-to-absolute s)
                (+ (org-today) days))))))

(defun elute-parent (pred)
  "Match when the DIRECT parent headline satisfies PRED."
  (lambda ()
    (save-excursion
      (and (org-up-heading-safe) (funcall pred)))))

(defun elute-ancestor (pred)
  "Match when ANY ancestor headline satisfies PRED."
  (lambda ()
    (save-excursion
      (let (hit)
        (while (and (not hit) (org-up-heading-safe))
          (setq hit (funcall pred)))
        hit))))

(provide 'elute)
;;; elute.el ends here
