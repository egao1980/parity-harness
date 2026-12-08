(in-package #:parity-harness)

(defclass harness ()
  ((name :initarg :name :reader harness-name
         :documentation "The parity system, e.g. \"a2a-parity\".")
   (env-prefix :initarg :env-prefix :reader harness-env-prefix
               :documentation "Prefix of the overrides, e.g. \"A2A_PARITY\".")
   (root :initarg :root :reader harness-root
         :documentation "Directory holding node/, python/ … peer programs."))
  (:documentation "One parity repo's peers: where they live and which
environment variables steer them."))

(defmethod print-object ((h harness) stream)
  (print-unreadable-object (h stream :type t)
    (format stream "~a" (harness-name h))))

(defun %env-prefix (name)
  (substitute #\_ #\- (string-upcase name)))

(defun make-harness (system &key env-prefix root)
  "Harness for the parity SYSTEM (a name string). ENV-PREFIX defaults to SYSTEM
upcased with - → _ (\"a2a-parity\" → \"A2A_PARITY\"); ROOT to SYSTEM's peers/."
  (check-type system string)
  (make-instance 'harness
                 :name system
                 :env-prefix (or env-prefix (%env-prefix system))
                 :root (uiop:ensure-directory-pathname
                        (or root (asdf:system-relative-pathname system "peers/")))))

(defun harness-env (harness suffix)
  "Value of <PREFIX>_<SUFFIX>, or NIL. SUFFIX is upcased, - → _."
  (uiop:getenv (format nil "~a_~a" (harness-env-prefix harness) (%env-prefix suffix))))

(defun env-off-p (name)
  "True when the variable NAME is 0, false, no or off."
  (and (member (uiop:getenv name) '("0" "false" "no" "off") :test #'string-equal) t))

(defun env-on-p (name)
  "True when NAME is set to anything but empty, 0, false, no or off."
  (let ((v (uiop:getenv name)))
    (and v (plusp (length v)) (not (env-off-p name)))))

(defun peers-enabled-p (harness)
  "Foreign peers run unless <PREFIX>_PEERS is off."
  (not (env-off-p (format nil "~a_PEERS" (harness-env-prefix harness)))))

(defun peer-file (harness relative)
  "RELATIVE (\"node/server.mjs\") under the harness root, as a pathname."
  (merge-pathnames relative (harness-root harness)))

(defun peer-files-p (harness &rest relatives)
  "True when every RELATIVE file or directory exists under the root."
  (every (lambda (r) (probe-file (peer-file harness r))) relatives))
