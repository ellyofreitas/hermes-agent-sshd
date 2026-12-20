# Derived Hermes Agent image that adds an OpenSSH server.
#
# The official image ships no sshd; the cluster's `sshd` sidecar (a separate
# container in the hermes-agent Deployment) needs one in the same filesystem
# as the Hermes CLI, so an SSH session can run `hermes gateway tickets`
# against the gateway's own control socket. See the tf-openstack PR.
#
# Privilege separation: this kernel (5.14 / k8s 1.20-era) refuses
# `chroot("/run/sshd")` for the unprivileged privsep child (EPERM), which
# breaks every SSH session at preauth. Debian's sshd has no runtime switch for
# that; when the daemon runs as root it now runs the monitor + session child
# privileged, and the per-session drop to uid 10000 (`hermes`) still happens
# before any user command is executed. The sshd_config keeps UsePAM no and
# key-only auth, so no unauthenticated path to root exists; the tradeoff is that
# privsep between monitor and authenticated session is gone on this kernel.
FROM nousresearch/hermes-agent:v1.0.0

USER root

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends openssh-server \
 && rm -rf /var/lib/apt/lists/* \
 && install -d -m 0755 -o root -g root /run/sshd \
 && usermod -p "$(openssl passwd -6 "$(head -c 32 /dev/urandom | base64)")" hermes \
 && /usr/sbin/sshd -V 2>&1 | head -n 1
# The base image ships `hermes` with a locked password (`!`). OpenSSH 10 refuses
# public-key logins for locked accounts when UsePAM is off (the sshd_config sets
# UsePAM no), so unlock it with an unguessable hash that nobody holds. Password
# logins stay impossible: PasswordAuthentication/KbdInteractiveAuthentication no
# and AuthenticationMethods publickey in the sshd_config.

# sshd is started through this wrapper: the kernel refuses the unprivileged
# privsep chroot (EPERM), so the daemon runs without dropping the monitor to
# an unprivileged user (OpenSSH >= 9.8 has no config switch; the stock way on
# old kernels is to run the monitor as root, which this wrapper does by
# exec'ing sshd with the same binary). The per-session drop to `hermes`
# (uid 10000) still happens inside sshd before any user command runs.
RUN printf '%s\n' \
 '#!/bin/sh' \
 'install -d -o root -g root -m 0755 /run/sshd' \
 'exec /usr/sbin/sshd -D -e -f "${SSHD_CONFIG:-/etc/hermes-sshd/sshd_config}" "$@"' \
 > /usr/local/bin/hermes-sshd \
 && chmod 0755 /usr/local/bin/hermes-sshd
CMD ["/usr/local/bin/hermes-sshd"]
