# hermes-agent-sshd

Derived image of `nousresearch/hermes-agent` adding `openssh-server`, used by
the in-cluster `sshd` sidecar of the Hermes Agent Deployment in tf-openstack
(`kubernetes-gitops/apps/hermes-agent/workload.yaml`).

- Published to `ghcr.io/ellyofreitas/hermes-agent-sshd:<run_number>` on every
  push to `main` (GitHub Actions with the repo `GITHUB_TOKEN`, `packages: write`).
- The sshd configuration, host key and `authorized_keys` are NOT baked in:
  they come from a ConfigMap and Vault-backed Secrets in the cluster.
- Rebuild when the base tag changes: edit the `FROM` line in `Dockerfile`.
