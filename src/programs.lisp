(in-package #:parity-harness)

(defun find-program (harness program)
  "Command string for PROGRAM, or NIL. <PREFIX>_<PROGRAM> (e.g. A2A_PARITY_NODE)
wins; else the PATH (cl-stack-pathlib:which, with PATHEXT on Windows). On
Windows a PATH hit returns the bare name: CreateProcess searches PATH itself,
and a `Program Files` path with spaces is not handed to UIOP."
  (or (harness-env harness program)
      (let ((hit (cl-stack-pathlib:which program)))
        (when hit
          (if (uiop:os-windows-p)
              program
              (uiop:native-namestring (cl-stack-pathlib:path-pathname hit)))))))

(defun probe-command (command &key timeout)
  "True when COMMAND (a list of strings) runs and exits 0. A program that
cannot be started is a NIL answer: this is a capability probe."
  (handler-case
      (zerop (stack-process:run command :output nil :error-output nil
                                        :timeout timeout))
    (stack-process:process-error () nil)))

;;; Node

(defun node-available-p (harness &rest files)
  "Peers on, node found, and every FILE (relative to the root) present."
  (and (peers-enabled-p harness)
       (find-program harness "node")
       (apply #'peer-files-p harness files)
       t))

(defun node-command (harness script &rest args)
  "(node <root>/node/SCRIPT . ARGS)."
  (list* (or (find-program harness "node")
             (error 'peer-runtime-missing :runtime "node"
                                          :message "node is not on PATH"))
         (uiop:native-namestring (peer-file harness (format nil "node/~a" script)))
         args))

;;; Python

(defun python-venv (harness)
  "The interpreter of <root>/python/.venv (uv sync), or NIL."
  (let ((root (peer-file harness "python/")))
    (find-if #'probe-file
             (list (merge-pathnames ".venv/bin/python" root)
                   (merge-pathnames ".venv/bin/python3" root)
                   (merge-pathnames ".venv/Scripts/python.exe" root)))))

(defun system-python (harness)
  "A system interpreter outside uv: <PREFIX>_PYTHON, /usr/bin/python3, then
python3 / python on PATH (python first on Windows)."
  (or (harness-env harness "python")
      (unless (uiop:os-windows-p)
        (when (probe-file "/usr/bin/python3") "/usr/bin/python3"))
      (if (uiop:os-windows-p)
          (or (find-program harness "python") (find-program harness "python3"))
          (or (find-program harness "python3") (find-program harness "python")))))

(defun python-available-p (harness &rest files)
  "Peers on, a Python runtime (venv, uv or system), and every FILE present."
  (and (peers-enabled-p harness)
       (or (python-venv harness) (find-program harness "uv") (system-python harness))
       (apply #'peer-files-p harness files)
       t))

(defun python-command (harness script &rest args)
  "Command for <root>/python/SCRIPT: the venv interpreter, else
`uv run --no-sync --project <root>/python python`, else the system python.
Always unbuffered (-u)."
  (let ((path (uiop:native-namestring
               (peer-file harness (format nil "python/~a" script))))
        (venv (python-venv harness))
        (uv (find-program harness "uv"))
        (sys (system-python harness)))
    (cond
      (venv (list* (uiop:native-namestring venv) "-u" path args))
      (uv (list* uv "run" "--no-sync"
                 "--project" (uiop:native-namestring (peer-file harness "python/"))
                 "python" "-u" path args))
      (sys (list* sys "-u" path args))
      (t (error 'peer-runtime-missing
                :runtime "python"
                :message (format nil "no python runtime for peer ~a" script))))))
