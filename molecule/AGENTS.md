# Molecule Agent Guide

This guide applies to the `molecule` subtree. Follow the repository-wide
[`AGENTS.md`](../AGENTS.md) as well.

## Scenario Configuration

- The HA scenario MUST enable `highAvailability` and the `postgresql`
  application. It needs at least three schedulable k3s nodes with enough
  capacity for three PostgreSQL instances and three Traefik replicas.
- Keep k3s test VMs at 8 GiB RAM, 4 CPUs, and 30 GiB disks, and keep at least
  three nodes labeled `public=true`. Lowering these resources or removing the
  labels leaves workloads pending and fails verification for capacity reasons
  instead of testing the cluster behavior.

## Verification

- Put post-deployment verification only in
  [`default/verify.yml`](default/verify.yml). Do not add a standalone
  verification playbook or role.
- Verify workload consequences rather than a specific kernel, AppArmor, or
  container-runtime symptom. Do not add `dmesg` signature checks or `k8s_exec`
  SQL probes when Kubernetes readiness already reflects the failure.
- Wait for the three expected PostgreSQL instance pods and verify all active
  pods are Ready. PGO pod readiness reflects Patroni health, while the expected
  pod count also catches chart regressions that render fewer than three
  replicas.
- Do not duplicate node readiness waits in verification; cluster setup already
  waits for nodes to become Ready.
- Prefer `kubernetes.core` modules over `kubectl` or `ansible.builtin.command`.
  Verification runs on the k3s control node, so keep `python3-kubernetes`
  installed there in [`default/prepare.yml`](default/prepare.yml).
- Keep failure diagnostics that show pod readiness and warning events so CI
  failures identify which workload stayed unready.

## Running Tests

- The scenario needs libvirt/KVM and normally runs in CI using
  [`.woodpecker/test.yaml`](../.woodpecker/test.yaml); do not duplicate the
  workflow tool list here.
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
