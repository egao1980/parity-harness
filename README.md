# parity-harness

Shared peer helpers for the cl-stack parity repos (`a2a-parity`, `ag-ui-parity`, `grpc-parity`, `mcp-parity`, `schema-parity`, `sse-parity`, `ws-parity`). Those repos check a cl-stack protocol against the official Python / Node / Go SDKs, which run as child processes ("peers").

Everything goes through the stack: program lookup is `cl-stack-pathlib:which` (PATHEXT on Windows), processes are `process-protocol`, ports are `io-socket`.

```lisp
(defparameter *harness* (parity-harness:make-harness "a2a-parity"))
;; env prefix A2A_PARITY, peers in <a2a-parity>/peers/

(parity-harness:python-available-p *harness* "python/http_server.py")
(let ((port (parity-harness:free-port)))
  (parity-harness:with-peer
      (peer (parity-harness:python-command *harness* "http_server.py" (princ-to-string port))
            :port port)
    (format nil "http://127.0.0.1:~a" port)))
```

| Function | What it does |
|---|---|
| `make-harness system &key env-prefix root` | One repo's peers. Prefix defaults to `SYSTEM` upcased, `-` → `_`; root to `peers/`. |
| `peers-enabled-p h` | False when `<PREFIX>_PEERS` is `0` / `false` / `no` / `off`. |
| `env-on-p` / `env-off-p` / `harness-env h suffix` | Environment switches. |
| `peer-file h rel` / `peer-files-p h &rest rels` | Files under the root. |
| `find-program h name` | `<PREFIX>_<NAME>` override, else PATH. On Windows a hit is the bare name (CreateProcess searches PATH). |
| `probe-command cmd` | T when `cmd` exits 0 (e.g. `python -c "import grpc"`, `go version`). |
| `node-available-p h &rest files` / `node-command h script &rest args` | Node peers in `node/`. |
| `python-available-p h &rest files` / `python-command h script &rest args` | Python peers in `python/`: `.venv` interpreter, else `uv run --no-sync --project python/`, else the system python. |
| `python-venv h` / `system-python h` | The venv interpreter; `<PREFIX>_PYTHON`, `/usr/bin/python3`, `python3`, `python`. |
| `free-port &key host` | A free TCP port. |
| `start-peer cmd &key port ready timeout directory env` → `peer` | Launch in its own process group, output to a log file, wait until ready. `:ready :port` (default) waits for TCP on `port`; a string waits for that text in the output (e.g. `"LISTEN"`). |
| `stop-peer peer` | Kill the peer and its children (`uv`, `go run`), reap, remove the log. |
| `with-peer (var cmd &rest keys) &body` / `call-with-peer` | Start, run the body, stop. |
| `run-peer cmd &key input directory env timeout output error-output` | Run to completion → `(values stdout stderr exit-code)`. |
| `peer-log-text peer` / `output-lines text` | Peer output; non-blank trimmed lines. |

Conditions: `parity-harness-error` → `peer-runtime-missing` (no node / python), `peer-start-error` (`command`, `log`, `cause`; the peer exited or never got ready).

## Changes

- **0.1.0:** first release, extracted from the parity repos' `peers.lisp` copies.

## License

MIT
