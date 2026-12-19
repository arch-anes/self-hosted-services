# Ansible Roles Agent Guide

This guide applies to the `roles` subtree. Follow the repository-wide
[`AGENTS.md`](../AGENTS.md) as well.

## Role Design

- You SHOULD prefer roles over direct tasks in playbooks.
- You MUST gate optional behavior with `when` clauses for `skip_*` variables.

## Module Usage

- You SHOULD prefer purpose-built Ansible modules over
  `ansible.builtin.command` or `ansible.builtin.shell` when a module exists.
  For example, use `kubernetes.core` modules instead of `kubectl`.
- You MUST check the documentation of an Ansible module or role (for example
  with `ansible-doc` or the role README) to confirm its supported options and
  behavior before using it.

## System Packages

- OS packages required by roles MUST be added to
  [`system_setup/tasks/packages.yml`](system_setup/tasks/packages.yml) instead
  of installing them separately in roles or Molecule preparation.

## Global Variables

- When you add a global Ansible variable, you MUST add it to the inventory
  example in [`../README.md`](../README.md) and to the `vars` section under
  `provisioner.inventory.hosts.all` in every applicable Molecule file.

## Role Schemas

- Inventory-visible role variables belong in
  `roles/<role>/meta/values.schema.json`.
- Do not duplicate role variables in `inventory.schema.json`; adding them to
  the role schema is enough. Add new role schemas to its `allOf` list.
- Close nested objects in role schemas so unknown nested keys fail.
- `roles/kubernetes_apps/meta/values.schema.json` MUST keep
  `chartValuesOverrides` as a partial object. Reference individual
  `charts/services/values.schema.json` properties, never its root, which
  requires every production value.

## Validation

- Before running Ansible playbooks or Molecule tests, you MUST install
  dependencies from the repository root with
  `ansible-galaxy install -r requirements.yml`.
- You MUST validate roles with `molecule test` in a sandbox.
- You SHOULD refer to
  [`../.woodpecker/test.yaml`](../.woodpecker/test.yaml) for dependencies and
  the canonical command flow.
- The root guide's permission requirement for `ansible-playbook` continues to
  apply.
