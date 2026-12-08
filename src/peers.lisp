(in-package #:parity-harness)

;;; Ports

(defun free-port (&key (host "127.0.0.1"))
  "A TCP port on HOST that was free a moment ago (bind port 0, read it, close)."
  (let ((listener (stack-io-socket:socket-listen host 0)))
    (unwind-protect (stack-io-socket:socket-listener-port listener)
      (stack-io-socket:close-listener listener))))

(defun %port-open-p (host port)
  (handler-case
      (progn (close (stack-io-socket:socket-connect host port :connect-timeout 0.2))
             t)
    (io-protocol:io-error () nil)))

;;; Peer processes

(defclass peer ()
  ((handle :initarg :handle :reader peer-handle
           :documentation "The process-protocol handle.")
   (command :initarg :command :reader peer-command)
   (port :initarg :port :initform nil :reader peer-port)
   (group :initarg :group :initform nil :reader %peer-group-p)
   (log :initarg :log :reader peer-log
        :documentation "File with the peer's stdout and stderr."))
  (:documentation "A foreign peer started by START-PEER."))

(defmethod print-object ((p peer) stream)
  (print-unreadable-object (p stream :type t)
    (format stream "~{~a~^ ~} port=~a" (peer-command p) (peer-port p))))

(defun peer-log-text (peer)
  "Everything the peer has printed so far."
  (if (probe-file (peer-log peer))
      (uiop:read-file-string (peer-log peer))
      ""))

(defun %start-failed (peer message &optional cause)
  (let ((log (peer-log-text peer)))
    (stop-peer peer)
    (error 'peer-start-error :command (peer-command peer) :log log
                             :message message :cause cause)))

(defun %now () (/ (get-internal-real-time) internal-time-units-per-second))

(defun %ready-p (peer ready host)
  (if (eq ready :port)
      (%port-open-p host (peer-port peer))
      (search ready (peer-log-text peer))))

(defun wait-for-port (peer &key (host "127.0.0.1") (timeout 60) (ready :port))
  "Wait until PEER is ready: READY :PORT → HOST:(PEER-PORT PEER) accepts TCP;
a string → the peer printed it (e.g. \"LISTEN\"). Signals PEER-START-ERROR,
after stopping the peer, when it exits first or TIMEOUT seconds pass."
  (let ((deadline (+ (%now) timeout)))
    (loop
      (when (%ready-p peer ready host)
        (return t))
      (unless (stack-process:alive-p (peer-handle peer))
        (%start-failed peer (format nil "peer exited with code ~a before it was ready"
                                    (stack-process:wait (peer-handle peer)))))
      (when (> (%now) deadline)
        (%start-failed peer (format nil "peer not ready (~a) on ~a:~a within ~a s"
                                    ready host (peer-port peer) timeout)))
      (sleep 0.05))))

(defun start-peer (command &key port (ready :port) (timeout 60) directory env
                                (host "127.0.0.1"))
  "Launch COMMAND (a list of strings) through process-protocol in its own
process group (when the backend supports it), stdout and stderr to a log file, and wait until it is READY
(see WAIT-FOR-PORT; :PORT needs PORT). We pick the port; the peer's stdout is
not parsed for it. → a PEER. Stop it with STOP-PEER."
  (when (and (eq ready :port) (null port))
    (error 'parity-harness-error :message "start-peer :ready :port needs :port"))
  (let* ((group (stack-process:supports-p :process-group))
         (log (uiop:with-temporary-file (:pathname p :keep t :prefix "peer-") p))
         (handle (handler-case
                     (stack-process:launch command
                                           :output log
                                           :error-output :output
                                           :directory directory
                                           :env env
                                           :process-group group)
                   (stack-process:process-error (e)
                     (uiop:delete-file-if-exists log)
                     (error 'peer-start-error :command command :cause e
                                              :message (format nil "~a" e)))))
         (peer (make-instance 'peer :handle handle :command command
                                    :port port :log log :group group)))
    (wait-for-port peer :host host :timeout timeout :ready ready)
    peer))

(defun stop-peer (peer)
  "Kill PEER and everything it started (uv, go run, npx children), reap it,
remove its log. NIL is ignored."
  (when peer
    (let ((h (peer-handle peer)))
      (when (stack-process:alive-p h)
        (stack-process:kill h :force t :tree (%peer-group-p peer)))
      (stack-process:wait h)
      (uiop:delete-file-if-exists (peer-log peer))))
  nil)

(defun call-with-peer (function command &rest keys)
  "START-PEER COMMAND with KEYS, call FUNCTION with the PEER, then STOP-PEER."
  (let ((peer (apply #'start-peer command keys)))
    (unwind-protect (funcall function peer)
      (stop-peer peer))))

(defmacro with-peer ((var command &rest keys) &body body)
  "Run BODY with VAR bound to a started PEER; it is stopped on exit."
  `(call-with-peer (lambda (,var) ,@body) ,command ,@keys))

;;; One-shot peers (clients, codecs)

(defun run-peer (command &key input directory env timeout
                              (output :string) (error-output :string))
  "Run COMMAND to completion through process-protocol. →
(values stdout stderr exit-code); a non-zero exit is returned, not signalled.
INPUT: string, octet vector, pathname or stream. OUTPUT / ERROR-OUTPUT:
:string (default), :octets or NIL."
  (multiple-value-bind (code out err)
      (stack-process:run command :input input :directory directory :env env
                                 :timeout timeout
                                 :output output :error-output error-output)
    (values out err code)))

(defun output-lines (text)
  "Non-blank lines of TEXT, trimmed."
  (loop for line in (uiop:split-string (or text "") :separator '(#\Newline))
        for trimmed = (string-trim '(#\Space #\Tab #\Return) line)
        when (plusp (length trimmed)) collect trimmed))
