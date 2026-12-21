#!/bin/sh
# Starts the TLS server and, depending on MODE, either churns the flags through memory
# (vulnerable build) or releases the Task 3 flag (patched build).
set -e

MODE="${MODE:-vuln}"
OPENSSL="${OPENSSL_HOME}/bin/openssl"

echo "[server] openssl build in use:"
"${OPENSSL}" version

echo "[server] starting s_server on :9443 (MODE=${MODE})"
# -www serves a trivial page; the heartbeat handler lives in libssl and is reachable
# regardless of the application, which is exactly why the vulnerable build leaks.
"${OPENSSL}" s_server -key /etc/server.key -cert /etc/server.crt \
    -accept 9443 -www -quiet &
SPID=$!

# Give s_server a moment to bind.
sleep 2

if [ "${MODE}" = "fixed" ]; then
    # Patched build (1.0.1g): Heartbleed is fixed, so there is nothing to leak. Prove the
    # patched service is live by releasing the Task 3 flag to the student-readable volume.
    mkdir -p /result
    printf 'FLAG3-%s\n' "${FLAG_TASK3}" > /result/flag_task3.txt
    echo "[server] patched service is up; Task 3 flag released to /result/flag_task3.txt"
else
    echo "[server] VULNERABLE build; starting activity daemon so secrets live in TLS memory"
    /opt/server-code/activity.sh &
fi

# Keep the container alive on the TLS server process.
wait "${SPID}"
