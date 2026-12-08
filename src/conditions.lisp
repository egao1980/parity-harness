(in-package #:parity-harness)

(define-condition parity-harness-error (error)
  ((message :initarg :message :initform nil
            :reader parity-harness-error-message))
  (:report (lambda (c s)
             (format s "~a" (or (parity-harness-error-message c)
                                "parity harness error")))))

(define-condition peer-runtime-missing (parity-harness-error)
  ((runtime :initarg :runtime :initform nil
            :reader peer-runtime-missing-runtime))
  (:documentation "No runtime (node, python, uv …) to run a peer."))

(define-condition peer-start-error (parity-harness-error)
  ((command :initarg :command :initform nil :reader peer-start-error-command)
   (log :initarg :log :initform "" :reader peer-start-error-log)
   (cause :initarg :cause :initform nil :reader peer-start-error-cause))
  (:report (lambda (c s)
             (format s "~a~%cmd: ~s~%log:~%~a"
                     (or (parity-harness-error-message c) "peer did not start")
                     (peer-start-error-command c)
                     (peer-start-error-log c))))
  (:documentation "A peer process exited or never became ready. LOG is its
combined stdout and stderr."))
