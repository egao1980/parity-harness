"""Test peer: `echo.py serve PORT` listens on 127.0.0.1:PORT;
`echo.py say TEXT` prints TEXT; `echo.py stdin` echoes stdin;
`echo.py fail` exits 3; `echo.py banner` prints LISTEN then sleeps."""
import socket
import sys
import time

mode = sys.argv[1]
if mode == "serve":
    s = socket.socket()
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("127.0.0.1", int(sys.argv[2])))
    s.listen(5)
    while True:
        c, _ = s.accept()
        c.close()
elif mode == "say":
    print(sys.argv[2])
    print("to stderr", file=sys.stderr)
elif mode == "stdin":
    sys.stdout.write(sys.stdin.read().upper())
elif mode == "fail":
    print("boom", file=sys.stderr)
    sys.exit(3)
elif mode == "banner":
    print("LISTEN 0", flush=True)
    time.sleep(60)
