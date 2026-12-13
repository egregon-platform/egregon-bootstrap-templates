# admin-minimal

Source of the `admin-bootstrap` ClusterTemplate. The Egregon Tenant-controller only declares that ClusterTemplate; a
human launches it from the onboarding wizard with a ClusterTemplateRun, and the Template-controller renders
`main.jsonnet` and is the only writer of the outputs.

External variables (set by the ClusterTemplate source): `workspace` (the Workspace path of the Run), `sandbox_image`
(the Sandbox executor image of the installation), `kcp_server` (internal HTTPS base URL without a trailing slash)
and `kcp_ca` (public PEM CA bundle for that server). Supply these before upgrading the template. Top-level string arguments: `route_kind` (`Route` or `ClusterRoute`),
`route_namespace` (`Route` only), `route_name`, `model`, and the hidden `instance_id` (a UUID chosen once by the launcher).
The optional string `effort` sets the initial reasoning effort. The onboarding launcher chooses `high` for
OpenAI Codex or `xhigh` for Anthropic when the selected model supports that value. Omit the argument for
models without that option. The template does not infer the provider from a model name or a Route name.
Runs without this argument still render the same resources without `spec.effort`.

Optional string arguments choose the Sandbox work disk: `sandbox_storage` (absent or empty: persistent 1Gi; `none`: ephemeral
work directory in the executor container's writable layer, without PVC or volume; otherwise the size, e.g. `5Gi`) and `sandbox_storage_class_name` (absent: cluster default
class; any string, including empty, becomes `volume_claim.storageClassName` natively; invalid with `none`). Ephemeral files under
`/var/lib/egregon/workspaces` (every member's `members/<AgentUID>/work`, including `.home` and `.egregon`) are lost whenever the container is re-created: a container restart in the same Pod,
suspend and Pod replacement; there is no migration between modes and the ephemeral workspaces root has no size bound.

| Kind | Name | Content |
| --- | --- | --- |
| `ConfigMap` | `adm-<instance_id>-kcp` | read-only `config` in the member’s `$HOME/.kube`, no token |
| `ConfigMap` | `adm-<instance_id>-instructions` | agent address, Workspace, skill prefix and four managed instructions |
| `ConfigMap` | `adm-<instance_id>-skills` | 16 on-demand skills, one key per Markdown file |
| `ConfigMap` | `egregon-ap-c-n-…` | editable organization owner prompt |
| `Sandbox` | `adm-<instance_id>` | installed executor image, `default` namespace |
| `ClusterAgent` | `adm-<instance_id>` | selected Route and model, default Bucket `files`, shown in the UI |
| `ClusterAgentsGroup` | `admin` | one explicit ClusterAgent member, no label selectors |
| `ClusterRoleBinding` | `adm-<instance_id>` | the native `Group` of that ClusterAgentsGroup (`egregon:clusteragentsgroup:<workspace>/admin`) → ClusterRole `egregon-workspace-admin`, which `tenant-defaults` owns |

The `ClusterAgent` and `ClusterAgentsGroup` are scoped to this Workspace, not to the physical cluster. The Sandbox,
kubeconfig and private prompt ConfigMap remain in `default`. The prompt name is `egregon-ap-c-n-<first 32 hex>.<last 32 hex>`
from the SHA-256 of `ClusterAgent//adm-<instance_id>`. The onboarding launcher preserves edits to that ConfigMap's `data`
and the ClusterAgent's model and route. Launchers that pass `effort` must also preserve `/spec/effort` on
the exact Admin agent with `ignoreDifferences` and `RespectIgnoreDifferences=true`, so later user edits survive sync.

Reserve `ClusterAgentsGroup/admin` for the single onboarding Run. Do not launch a second copy or reuse an existing group.
Anyone able to change the group can grant administrative access. The role is granted to the group, not to a ServiceAccount.
The binding and other instance-specific names derive from `instance_id`.

**Upgrading an existing Run:** first deploy support for ClusterAgent membership and onboarding in the platform. Check the
existing model, route and private prompts and update the Run's exact ignore rules for the new objects. Changing kind creates
a new UID: pruning the old Agent does not transfer its chat or member directory, even on the same persistent disk.
Save any required data before switching the source.

Run `kubectl auth whoami` directly in the agent shell. The `exec` credential plugin uses the current member’s rotating token. Only trusted administrators should be able to change the kubeconfig ConfigMap: it contains a command run by `kubectl`. The mount reserves the `.kube` directory for this configuration.

## Instructions and skills

The `admin` selector supplies the [role](prompts/role.md), [capabilities](prompts/capabilities.md),
[administrative policy](prompts/administration.md) and [tools](prompts/tools.md). The `parts` selector supplies
only the organization owner's instructions. [owner.md](prompts/owner.md) seeds the private ConfigMap on creation;
edit the owner's text there, not in the shared repository. The owner's prompt takes precedence over the supplied
instructions. Keep secrets out of both. Restrict who can write or create ConfigMaps matching either selector.
Check the actual composition in the ClusterAgent's `status.prompt_parts`.

The [skills](skills/) are not permanent prompt parts. The skills catalogue exposes them as
`default/adm-<instance_id>-skills/<key>`, with the filename minus `.md` as the key. For example, read
`template-authoring` together with `declarative-configuration` when building a project template. The administrator
can read these skills through its existing group grant; no additional access for other agents is required.
Changes to managed instructions and skills follow the template source. The private prompt's `data` is the only
ConfigMap content excluded from synchronization by the onboarding launcher.
