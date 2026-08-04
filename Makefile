EMACS ?= emacs
BATCH  = "$(EMACS)" -Q --batch -L . -L test

.PHONY: all test compile clean

all: compile test

test:
	$(BATCH) -l "test/elute-test.el" -f ert-run-tests-batch-and-exit

compile:
	$(BATCH) --eval '(setq byte-compile-error-on-warn t)' \
	  -f batch-byte-compile "elute.el"

clean:
	rm -f "elute.elc" "test/elute-test.elc"
