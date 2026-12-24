(defsystem "parity-harness"
  :version "0.1.0"
  :description "Shared peer harness for cl-stack parity repos: program lookup, free ports, peer processes, Python and Node probes"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "cl-stack-pathlib" "0.12.0")
               (:version "process-protocol" "0.4.0")
               (:version "process-backend-uiop" "0.3.5")
               (:version "io-socket" "0.10.0")
               "uiop")
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "conditions")
               (:file "harness")
               (:file "programs")
               (:file "peers"))
  :in-order-to ((test-op (test-op "parity-harness/tests"))))

(defsystem "parity-harness/tests"
  :depends-on ("parity-harness" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "harness-test")
               (:file "peers-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
