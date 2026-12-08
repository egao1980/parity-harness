(defpackage #:parity-harness/tests
  (:use #:cl #:rove #:parity-harness))

(in-package #:parity-harness/tests)

(defparameter *h*
  (make-harness "parity-harness"
                :root (asdf:system-relative-pathname "parity-harness" "tests/peers/"))
  "Harness over tests/peers/ (python/echo.py, node/echo.mjs).")

(defun python ()
  (system-python *h*))
