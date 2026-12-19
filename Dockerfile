# Derived Hermes Agent image that adds an OpenSSH server.
#
# The official image ships no sshd; the cluster's `sshd` sidecar (a separate
# container in the hermes-agent Deployment) needs one in the same filesystem
# as the Hermes CLI, so an SSH session can run `hermes gateway tickets`
# against the gateway's own control socket. See the tf-openstack PR.
FROM nousresearch/hermes-agent:v1.0.0

USER root

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends openssh-server \
 && rm -rf /var/lib/apt/lists/* \
 && install -d -m 0755 -o root -g root /run/sshd \
 && /usr/sbin/sshd -V 2>&1 | head -n 1

# The sidecar passes its own -f <sshd_config>; this is only the image default
# so a bare `docker run` starts the daemon in the foreground.
CMD ["/usr/sbin/sshd", "-D", "-e", "-f", "/etc/hermes-sshd/sshd_config"]
