# Molecule Agent Guide

This guide applies to the `molecule` subtree. Follow the repository-wide
[`AGENTS.md`](../AGENTS.md) and the shared Ansible rules in
[`../roles/AGENTS.md`](../roles/AGENTS.md) as well.

## Verification

- Put post-deployment verification only in
  [`default/verify.yml`](default/verify.yml). Do not add a standalone
  verification playbook or role.
- Verify workload consequences rather than a specific kernel, AppArmor, or
  container-runtime symptom. Do not add `dmesg` signature checks or `k8s_exec`
  SQL probes when Kubernetes readiness already reflects the failure.
- Check expected replica counts directly instead of deriving them from the
  cluster resource spec: PGO pod readiness reflects Patroni health, but taking
  the expected count from the same object under test misses chart regressions
  that render too few replicas.
- Do not duplicate node readiness waits in verification; cluster setup already
  waits for nodes to become Ready.
- A failed readiness wait is hard to diagnose from Ansible's retry output alone;
  keep failure diagnostics that print pod readiness and warning events.

## Running Tests

- Full Molecule runs need libvirt/KVM; use
  [`.woodpecker/test.yaml`](../.woodpecker/test.yaml) when local KVM is
  unavailable.
- To validate a feature branch without adding commits to it, push a temporary
  branch with the workflow temporarily enabled, then delete the branch and any
  test-only workarounds afterward.
- `prepare.yml` upgrades all Ubuntu packages and reboots the VMs, so the kernel
  and container runtime can change between runs. To compare against a
  known-good baseline, hold `linux-image-virtual` and `linux-virtual` on the
  temporary test branch only; do not pin them in normal scenario files.
- If package upgrades fail because an Ubuntu mirror returns 404 for an indexed
  package, treat it as transient mirror inconsistency: rerun or pin a working
  `security.ubuntu.com` backend on the temporary test branch. Do not change
  verification code for infrastructure failures.
