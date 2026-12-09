FROM alpine:latest as download

ARG ALPINE_VERSION=3.25.0
COPY get-alpine-minirootfs.sh get-alpine-minirootfs.sh
RUN set -eux; \
    apkArch="$(apk --print-arch)"; \
    sh get-alpine-minirootfs.sh $ALPINE_VERSION $apkArch /tmp ;\
    mkdir -p /rootfs/ ;\
    tar -xzf /tmp/alpine-minirootfs-$ALPINE_VERSION-$apkArch.tar.gz -C /rootfs/

FROM scratch
COPY --from=download /rootfs/ /
ARG S6_OVERLAY_VERSION=3.2.3.2
RUN set -eux; \
    apk update && \
    apk update ;\
    apk del -r scanelf musl-utils ;\
    apk upgrade --no-cache -a --prune ;\
    apk cache --purge clean ;\
    apk add --no-cache nginx openssh-server-pam openssh-sftp-server sudo logrotate && \
    # Generate SSH host keys
    ssh-keygen -A && \
    # Create necessary directories for s6-overlay services
    mkdir -p /etc/s6-overlay/s6-rc.d/nginx /etc/s6-overlay/s6-rc.d/sshd && \
    # Setup SSHD configuration
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/g' /etc/ssh/sshd_config && \
    # Install s6-overlay
    wget https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz -O /tmp/noarch.tar.xz && \
    tar -C / -Jxpf /tmp/noarch.tar.xz && \
    OVERLAY_ARCH="$(apk --print-arch)"; \
    wget https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-${OVERLAY_ARCH}.tar.xz -O /tmp/${OVERLAY_ARCH}.tar.xz && \
    tar -C / -Jxpf /tmp/${OVERLAY_ARCH}.tar.xz && \
    rm /tmp/*.tar.xz && \
    rm -rf /etc/logrotate.d && \
    rm -rf $HOME/.cache

# Copy all setup
COPY root/ /

# Expose ports
EXPOSE 2222 8080

# Use s6-overlay init as entrypoint
ENTRYPOINT ["/init"]
