#!/bin/sh
# Simulates legitimate traffic so the server's heap is full of secrets for Heartbleed to
# leak. Without activity, the SEED lab notes you cannot steal anything useful -- this daemon
# is what makes the attack deterministic in an unattended sandbox.
#
# Each secret is tagged with a short, greppable prefix (FLAG1- / FLAG2-) so students can
# find it in the memory dump. The value AFTER the prefix is the APG flag they submit.
OPENSSL="${OPENSSL_HOME}/bin/openssl"
F1="${FLAG_TASK1}"
F2="${FLAG_TASK2}"

send() {
    # $1 = request bytes. Connect with the (same vulnerable) client; data lands in s_server heap.
    printf '%b' "$1" | "${OPENSSL}" s_client -connect 127.0.0.1:9443 -quiet >/dev/null 2>&1 || true
}

while true; do
    # (1) Admin "logs in" -- session cookie + secret pass through TLS buffers. (short secret)
    send "GET /elgg/login HTTP/1.0\r\nHost: www.heartbleedlabelgg.com\r\nCookie: Elgg=sess_admin; secret=FLAG1-${F1}\r\nUser-Agent: elgg-admin\r\n\r\n"
    sleep 1

    # (2) Admin sends Boby a long private message -- a bigger blob in the heap, so a very
    #     small heartbeat length is less likely to reach it (ties into the Task 2 discussion).
    send "POST /elgg/messages/send HTTP/1.0\r\nHost: www.heartbleedlabelgg.com\r\nContent-Type: application/x-www-form-urlencoded\r\nContent-Length: 190\r\n\r\nto=boby&subject=private&body=Boby, keep this between us. The admin vault token is FLAG2-${F2} -- do not post it anywhere on the ELGG network or share it with other members. Thanks, admin.\r\n\r\n"
    sleep 2
done
