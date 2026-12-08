(in-package #:parity-harness/tests)

(deftest make-harness-defaults
  (let ((h (make-harness "a2a-parity" :root "/tmp/peers/")))
    (ok (string= "A2A_PARITY" (harness-env-prefix h)))
    (ok (string= "a2a-parity" (harness-name h)))
    (ok (equal #p"/tmp/peers/node/server.mjs" (peer-file h "node/server.mjs")))))

(deftest env-switches
  (ok (null (env-off-p "PARITY_HARNESS_SURELY_UNSET_VAR")))
  (ok (null (env-on-p "PARITY_HARNESS_SURELY_UNSET_VAR")))
  (ok (peers-enabled-p (make-harness "no-such-parity" :root "/tmp/"))))

(deftest peer-files
  (ok (peer-files-p *h* "python/echo.py" "node/echo.mjs"))
  (ng (peer-files-p *h* "python/echo.py" "python/missing.py")))

(deftest find-program-on-path
  (ng (find-program *h* "parity-harness-no-such-program"))
  (unless (uiop:os-windows-p)
    (ok (search "sh" (find-program *h* "sh"))))
  (let ((p (python)))
    (when p
      (ok (probe-command (list p "-c" "pass")))
      (ng (probe-command (list p "-c" "import sys; sys.exit(1)")))))
  (ng (probe-command (list "parity-harness-no-such-program"))))

(deftest python-command-shape
  (if (python-available-p *h* "python/echo.py")
      (let ((cmd (python-command *h* "echo.py" "say" "x")))
        (ok (member "-u" cmd :test #'string=))
        (ok (equal '("say" "x") (last cmd 2)))
        (ok (search "echo.py" (nth (- (length cmd) 3) cmd))))
      (skip "no python runtime")))

(deftest node-command-shape
  (if (node-available-p *h* "node/echo.mjs")
      (multiple-value-bind (out err code)
          (run-peer (node-command *h* "echo.mjs" "a" "b"))
        (declare (ignore err))
        (ok (eql 0 code))
        (ok (equal '("a b") (output-lines out))))
      (skip "no node")))
