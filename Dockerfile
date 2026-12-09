FROM scratch
ARG ALPINE_VERSION
ARG ARCH
ADD alpine-minirootfs-$ALPINE_VERSION-$ARCH.tar.gz /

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
    case "$ARCH" in \
        x86_64) OVERLAY_ARCH='x86_64' ;; \
        aarch64) OVERLAY_ARCH='aarch64' ;; \
        riscv64) OVERLAY_ARCH='riscv64' ;; \
        *) echo >&2 "unsupported architecture: $apkArch"; exit 1 ;; \
    esac; \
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
