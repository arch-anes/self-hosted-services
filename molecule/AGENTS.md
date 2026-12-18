# Molecule Agent Guide

This guide applies to the `molecule` subtree. Follow the repository-wide
[`AGENTS.md`](../AGENTS.md) and the shared Ansible rules in
[`../roles/AGENTS.md`](../roles/AGENTS.md) as well.

## Verification

- Post-deployment verification SHOULD live in
  [`default/verify.yml`](default/verify.yml), unless a standalone verification
  playbook or role is deemed necessary.
- Verify workload consequences rather than a specific kernel, AppArmor, or
  container-runtime symptom. Do not add `dmesg` signature checks or `k8s_exec`
  SQL probes when Kubernetes readiness already reflects the failure.
- Check expected replica counts directly instead of deriving them from the
  cluster resource spec: database pod readiness reflects database health, but taking
  the expected count from the same object under test misses chart regressions
  that render too few replicas.
- Do not duplicate checks that cluster setup already performs; verification
  should focus on deployed workload consequences.
- A failed readiness wait is hard to diagnose from Ansible's retry output alone;
  keep failure diagnostics that print pod readiness and warning events.

## Running Tests

- Run full Molecule validation through
  [`.woodpecker/test.yaml`](../.woodpecker/test.yaml).
- To validate a feature branch without adding commits to it, push a temporary
  branch with the workflow temporarily enabled, then delete the branch and any
  test-only workarounds afterward.
