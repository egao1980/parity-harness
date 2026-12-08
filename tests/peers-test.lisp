(in-package #:parity-harness/tests)

(defun echo (&rest args)
  (apply #'python-command *h* "echo.py" args))

(deftest free-port-is-bindable
  (let ((port (free-port)))
    (ok (typep port '(integer 1 65535)))
    (let ((l (stack-io-socket:socket-listen "127.0.0.1" port)))
      (ok l)
      (stack-io-socket:close-listener l))))

(deftest output-lines-trims
  (ok (equal '("a" "b") (output-lines (format nil "a~C~%~%  b  ~%" #\Return))))
  (ok (null (output-lines nil))))

(deftest run-peer-captures
  (if (python)
      (progn
        (multiple-value-bind (out err code) (run-peer (echo "say" "hi"))
          (ok (eql 0 code))
          (ok (equal '("hi") (output-lines out)))
          (ok (search "to stderr" err)))
        (multiple-value-bind (out err code) (run-peer (echo "stdin") :input "abc")
          (declare (ignore err))
          (ok (eql 0 code))
          (ok (equal '("ABC") (output-lines out))))
        (multiple-value-bind (out err code) (run-peer (echo "fail"))
          (declare (ignore out))
          (ok (eql 3 code))
          (ok (search "boom" err))))
      (skip "no python")))

(deftest start-peer-waits-for-port
  (if (python)
      (let ((port (free-port)))
        (with-peer (p (echo "serve" (princ-to-string port)) :port port :timeout 60)
          (ok (eql port (peer-port p)))
          (ok (stack-process:alive-p (peer-handle p)))
          (ok (close (stack-io-socket:socket-connect "127.0.0.1" port
                                                     :connect-timeout 5))))
        ;; stopped: nothing listens any more
        (ok (signals (stack-io-socket:socket-connect "127.0.0.1" port
                                                     :connect-timeout 2)
                     'io-protocol:io-error)))
      (skip "no python")))

(deftest start-peer-waits-for-banner
  (if (python)
      (let ((peer (start-peer (echo "banner") :ready "LISTEN" :timeout 60)))
        (unwind-protect
             (ok (search "LISTEN" (peer-log-text peer)))
          (stop-peer peer))
        (ok (not (probe-file (peer-log peer)))))
      (skip "no python")))

(deftest start-peer-reports-early-exit
  (if (python)
      (let ((port (free-port)))
        (handler-case
            (progn (start-peer (echo "fail") :port port :timeout 30)
                   (fail "no error"))
          (peer-start-error (e)
            (pass "peer-start-error")
            (ok (search "boom" (peer-start-error-log e)))
            (ok (search "boom" (princ-to-string e))))))
      (skip "no python")))

(deftest start-peer-unknown-program
  (ok (signals (start-peer (list "parity-harness-no-such-program") :port 1 :timeout 1)
               'peer-start-error)))
