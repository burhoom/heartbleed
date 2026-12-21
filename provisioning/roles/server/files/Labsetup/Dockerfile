# Builds a TLS server linked against a deliberately vulnerable OpenSSL.
#   OPENSSL_VERSION=1.0.1f -> Heartbleed-vulnerable (the victim service)
#   OPENSSL_VERSION=1.0.1g -> patched build used for the Task 3 "fix & verify" step
#
# gcc:4.9 gives an era-appropriate toolchain (OpenSSL 1.0.1x does not build cleanly on
# modern gcc/glibc). The library is configured with `no-asm` and built with a SERIAL `make`
# (no -j): OpenSSL 1.0.1's hand-written perlasm and its non-parallel-safe Makefile are the
# two usual causes of a `make` failure here, and both are avoided this way (the Heartbleed
# bug is in the C heartbeat code, so `no-asm` does not affect the vulnerability).
# The gcc:4.9 base image is pulled from Docker Hub at build time, so
# the sandbox needs outbound internet (topology.yml wires a router + WAN). The OpenSSL
# SOURCE is vendored next to this Dockerfile (openssl-<ver>.tar.gz) and COPYed in, so the
# build does NOT depend on openssl.org/ftp being reachable - a common build-time failure.
FROM gcc:4.9

ARG OPENSSL_VERSION=1.0.1f
ENV OPENSSL_VERSION=${OPENSSL_VERSION}
ENV OPENSSL_HOME=/usr/local/ssl-${OPENSSL_VERSION}
ENV LD_LIBRARY_PATH=/usr/local/ssl-${OPENSSL_VERSION}/lib

WORKDIR /build

# Vendored source tarball (preferred). If for some reason it is missing, fall back to
# the public OpenSSL archives.
COPY openssl-${OPENSSL_VERSION}.tar.gz /build/src.tgz

RUN set -eux; \
    if [ ! -s /build/src.tgz ]; then \
      url_old="https://www.openssl.org/source/old/1.0.1/openssl-${OPENSSL_VERSION}.tar.gz"; \
      url_ftp="https://ftp.openssl.org/source/old/1.0.1/openssl-${OPENSSL_VERSION}.tar.gz"; \
      (wget -q "$url_old" -O /build/src.tgz || wget -q "$url_ftp" -O /build/src.tgz); \
    fi; \
    tar xzf /build/src.tgz; \
    cd "openssl-${OPENSSL_VERSION}"; \
    echo "=== configuring openssl ${OPENSSL_VERSION} ==="; \
    ./config --prefix="${OPENSSL_HOME}" no-asm shared; \
    echo "=== make depend ==="; \
    make depend; \
    echo "=== make (serial) ==="; \
    make; \
    echo "=== make install_sw ==="; \
    make install_sw; \
    cd /; rm -rf /build

# Self-signed cert for the TLS service (generated with the just-built openssl).
RUN "${OPENSSL_HOME}/bin/openssl" req -x509 -newkey rsa:2048 -nodes \
      -keyout /etc/server.key -out /etc/server.crt -days 3650 \
      -subj "/C=US/ST=NY/L=Syracuse/O=SEED/CN=www.heartbleedlabelgg.com"

COPY server-code/ /opt/server-code/
RUN chmod +x /opt/server-code/*.sh

EXPOSE 9443
ENTRYPOINT ["/opt/server-code/entrypoint.sh"]
