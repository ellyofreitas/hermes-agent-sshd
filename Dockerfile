# Derived Hermes Agent image that adds an OpenSSH server.
#
# The official image ships no sshd; the cluster's `sshd` sidecar (a separate
# container in the hermes-agent Deployment) needs one in the same filesystem
# as the Hermes CLI, so an SSH session can run `hermes gateway tickets`
# against the gateway's own control socket. See the tf-openstack PR.
#
# Privilege separation: sshd's unprivileged privsep child needs
# CAP_SYS_CHROOT to chroot("/run/sshd"). The k8s sidecar therefore keeps
# CHOWN, SETGID, SETUID and SYS_CHROOT (drop ALL otherwise), and the CI below
# runs with the same capability set so a regression in that list fails here.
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

# The sidecar passes its own -f <sshd_config>; this is only the image default
# so a bare `docker run` starts the daemon in the foreground.
CMD ["/usr/sbin/sshd", "-D", "-e", "-f", "/etc/hermes-sshd/sshd_config"]
