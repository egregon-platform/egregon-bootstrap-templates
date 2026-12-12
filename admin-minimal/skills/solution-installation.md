# Finding, installing and maintaining a solution

Use this for both existing solutions and your own templates. First understand what the person wants to achieve and who will use it. For choosing or writing sources, use `template-authoring`. Agreement to look at a solution is not agreement to install it.

## Find a suitable solution

Inspect the organization's existing Runs and sources. Look for `template/…/invoke` and `clustertemplate/…/invoke` in `egregon --help`. Identify the exact source: URL, path, version, maintainer and available actions. The command catalogue depends on permissions. A missing command is not a reason to duplicate an existing solution.

For an external solution, determine whether it comes as a ready-to-use source or a library to include in a project. Read the source, not just its description: what it creates, who gets access, what runs automatically, where data goes and what survives deletion. Compare that with the organization's actual capabilities. Don't present an educational example as a ready-to-use service.

For example, for a development team, distinguish renderer access to the template from worker access to the product. Check routes for the roles, Sandbox, storage, repository access and required permissions. If the solution uses memory, check its dependencies separately. Studying a project for the first time does not require write access to the default branch.

## Install

Create or select a verified source without duplicating it. For an MCP launch, read `egregon help` for that source's `invoke`. Choose the Run kind according to outputs, not the source name. Check ownership, lifetime, name and absence of conflicts. For an installation that should follow its source automatically, agree on the consequences of pruning and self-healing. Example for `review-guide` from `template-authoring`:

```sh
egregon help template/support/review-guide/invoke
egregon template/support/review-guide/invoke \
  --bind template_run=templaterun:support/orders-guide --args - <<'JSON'
{
  "run_kind": "TemplateRun", "run_namespace": "support", "run_name": "orders-guide",
  "parameters": {"directory":{"jsonnet":{"tlas":[
    {"name":"project","value":"orders","code":false}
  ]}}},
  "syncPolicy": {"automated":{"enabled":true,"prune":true,"selfHeal":true}}
}
JSON
```

For a Workspace-wide Run, set `run_kind: ClusterTemplateRun`, omit `run_namespace` and use the binding `template_run=clustertemplaterun:<name>`. If needed, `default_namespace` supplies the namespace for outputs without their own. Follow the specific parameter schema. Pass string TLAs to Jsonnet as data, not code. For a literal `$`, account for renderer substitution (`$$`). Do not pass secrets. To pin an existing source object, you can supply its `--target-uid`. A Run not yet created has no UID.

A successful `invoke` means creation. Retain both references from the response, including UIDs. If the outcome is unknown, look up the original kind, name and namespace and check the owner and configuration. Do not repeat the call under a new name. `already_exists` does not authorize reusing someone else's object.

## Get to a useful result

Compare the Run's generation with `status.observed_generation`. Check `status.template`, `status.sync` including revision, `status.health`, conditions and outputs. For the example above, verify that the intended reader can open `support/orders-review/review-ticket`. For a team, check that the employee sees the right chat and can submit a first task, and that the worker has the required access. Distinguish successful installation from a task accepted for execution.

For failures, start with the first broken link: source → parameters and rendering → application and ownership → dependency readiness → user action. Don't delete a working installation to fix a typo.

## Update or remove

- The source owns the version and directory. The Run owns instance parameters and synchronization. When using `egregon run patch`, read `egregon help run patch`. Pass fields without a `spec` wrapper. Arrays, including `tlas` and `ignoreDifferences`, are replaced in full. Preserve unrelated settings.
- `selfHeal` corrects external changes. `prune` removes resources no longer in the desired set. Before an update compare the sets and manually editable fields. To leave a value under owner control, use narrowly targeted `ignoreDifferences` plus `RespectIgnoreDifferences=true` for application. This does not protect against object deletion or a change of kind.
- Before reverting, check parameter, state and data compatibility. Reverting a commit does not restore deleted data. To release resources temporarily, consider hibernation instead of deletion. Archives are addressed by `run_id`, not a former name.
- For deletion, identify the exact Run, current UID, owner, dependent resources and what must be kept. Read `egregon help clustermcp/template-runs/delete_run`. For authorized deletion of the example above only, use `egregon run delete orders-guide -n support`. For a live ClusterTemplateRun, use `--cluster` without `-n`. `delete_accepted` does not mean the outputs have disappeared. Verify the result. If deletion stalls, find out which controller is holding the object and what still needs to finish.

## When direct Workspace API access is more convenient

Manage `TemplateRun` and `ClusterTemplateRun` through your Workspace API when that suits the task. Access to MCP and permissions on the resource differ. Before making a direct request, check your identity and permission for the operation. See `workspace-management`. When creating a Run, remember that `invoke` assigns a verified owner automatically. Do not attribute ownership to someone else.

For example, suppose an active `TemplateRun` needs automatic hibernation. If `patch_run` does not accept `hibernate_after` for a live Run, check for `spec.hibernate_after` in the `TemplateRun` schema and change that field on the Run itself. Don't delete and recreate the whole installation for one setting.

When repairing a failure, check UID and `resourceVersion`, change only the necessary fields and verify the result after synchronization. If a parent template sets the field, `selfHeal` can revert your change. Record permanent fixes in the source.

References: `reference/tools/template-runs`, `reference/common/template-run-status`, `reference/common/template-run-controls`.
