FROM alpine:3.22@sha256:5291449c3df73caf6ed85e649dec1b9e818b39a5d8c871e97afc13e9cd5e8fa8

ARG TARGETARCH

RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) apk_arch='x86_64'; apk_sha256='73498d8419f4579effcd3948e5860f8ec058e8ae4d52f86d2fcf7550606f9c77' ;; \
      arm64) apk_arch='aarch64'; apk_sha256='8a3a9d086d4fa14ee9ab66ef38827040b169eb2d42c0c1e4ce597c0b82717e35' ;; \
      *) echo "Unsupported MinIO release architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    wget -q -O /tmp/minio.apk "https://github.com/minio/minio/releases/download/RELEASE.2025-04-22T22-12-26Z/minio_20250422221226.0.0_${apk_arch}.apk"; \
    echo "${apk_sha256}  /tmp/minio.apk" | sha256sum -c -; \
    apk add --no-cache --allow-untrusted /tmp/minio.apk; \
    rm /tmp/minio.apk; \
    addgroup -S -g 10001 minio; \
    adduser -S -D -H -u 10001 -G minio minio; \
    mkdir -p /data; \
    chown 10001:10001 /data /usr/local/bin/minio

USER 10001:10001
VOLUME ["/data"]
ENTRYPOINT ["/usr/local/bin/minio"]

LABEL org.opencontainers.image.title="Reunitool local MinIO wrapper" \
      org.opencontainers.image.description="Local wrapper around the checksum-verified upstream MinIO release binary; not an upstream container image." \
      org.opencontainers.image.source="https://github.com/minio/minio" \
      org.opencontainers.image.revision="0d7408fc9969caf07de6a8c3a84f9fbb10a6739e" \
      org.opencontainers.image.version="RELEASE.2025-04-22T22-12-26Z" \
      org.opencontainers.image.licenses="AGPL-3.0"
