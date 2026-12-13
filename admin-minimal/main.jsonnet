// The onboarding Run owns the Workspace's admin group. Only its explicit ClusterAgent member receives the grant.
local agentPrompts = import '../libs/agent-prompts.libsonnet';
local egregon = import '../libs/egregon.libsonnet';
local k8s = import '../libs/k8s.libsonnet';

local workspace = std.extVar('workspace');
local sandboxImage = std.extVar('sandbox_image');
local namespace = 'default';
local adminGroup = 'admin';

// sandbox_storage: '' = default 1Gi persistent disk, 'none' = ephemeral work directory in the container's writable layer, otherwise a size.
// sandbox_storage_class_name: absent = cluster default class; any string, including '', is passed natively.
function(route_kind, route_name, model, instance_id, route_namespace='', sandbox_storage='', sandbox_storage_class_name=null)
  // Match the logical model IDs from the onboarding catalogue, not upstream aliases.
  local effort =
    if std.startsWith(model, 'gpt-') then 'high'
    else if std.member(['claude-opus-4-5', 'claude-opus-4-6', 'claude-sonnet-4-6'], model) then 'high'
    else if model == 'claude-haiku-4-5' then null
    else if std.startsWith(model, 'claude-') then 'xhigh'
    else null;
  local name = 'adm-' + instance_id;
  local configName = name + '-kcp';
  local storage = if sandbox_storage == '' then '1Gi' else if sandbox_storage == 'none' then null else sandbox_storage;
  local skillsName = name + '-skills';
  local systemLabels = { 'egregon.ai/admin-instructions': name };
  local owner = agentPrompts.bundle('ClusterAgent', name, null, namespace, {
    normal: { 'owner.md': importstr 'prompts/owner.md' },
  }, { 'egregon.ai/sync-wave': '0' });
  owner.config_maps + [
    {
      apiVersion: 'v1',
      kind: 'ConfigMap',
      metadata: {
        name: name + '-instructions',
        namespace: namespace,
        labels: systemLabels,
        annotations: { 'egregon.ai/sync-wave': '0' },
      },
      data: {
        '00-context': 'Your Egregon address is ClusterAgent `' + name + '` (CLI: `--kind ClusterAgent --name ' + name + '`, no namespace). ' +
                      'Your Workspace is `' + workspace + '`. Read the Admin skills at `' + namespace + '/' + skillsName + '/<key>`. ' +
                      'The separate `parts` selector supplies the organization owner’s prompt; `admin` supplies the platform instructions.',
        '10-role': importstr 'prompts/role.md',
        '20-capabilities': importstr 'prompts/capabilities.md',
        '30-administration': importstr 'prompts/administration.md',
        '40-tools': importstr 'prompts/tools.md',
      },
    },
    {
      apiVersion: 'v1',
      kind: 'ConfigMap',
      metadata: {
        name: skillsName,
        namespace: namespace,
        annotations: { 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '0' },
      },
      data: {
        'a2ui': importstr 'skills/a2ui.md',
        'agent-authoring': importstr 'skills/agent-authoring.md',
        'automation': importstr 'skills/automation.md',
        'cloud-access': importstr 'skills/cloud-access.md',
        'declarative-configuration': importstr 'skills/declarative-configuration.md',
        'github': importstr 'skills/github.md',
        'mcp-authoring': importstr 'skills/mcp-authoring.md',
        'memory-management': importstr 'skills/memory-management.md',
        'model-management': importstr 'skills/model-management.md',
        'protocol-adapter-authoring': importstr 'skills/protocol-adapter-authoring.md',
        'secrets': importstr 'skills/secrets.md',
        'solution-installation': importstr 'skills/solution-installation.md',
        'template-authoring': importstr 'skills/template-authoring.md',
        'user-management': importstr 'skills/user-management.md',
        'workspace-management': importstr 'skills/workspace-management.md',
        'workspace-observability': importstr 'skills/workspace-observability.md',
      },
    },
    {
      apiVersion: 'v1',
      kind: 'ConfigMap',
      metadata: { name: configName, namespace: namespace, annotations: { 'egregon.ai/sync-wave': '0' } },
      data: { config: std.manifestJson(egregon.kubeconfig(std.extVar('kcp_server'), std.extVar('kcp_ca'), workspace, namespace)) },
    },
    egregon.sandbox(name, namespace, sandboxImage, wave=1, storage=storage, storage_class_name=sandbox_storage_class_name) {
      spec+: {
        volumes: [{ name: 'kubeconfig', configMap: { name: configName } }],
        volume_mounts: [{ name: 'kubeconfig', mountPath: '/work/.home/.kube', readOnly: true }],
      },
    },
    {
      apiVersion: 'egregon.ai/v1alpha1',
      kind: 'ClusterAgent',
      metadata: {
        name: name,
        annotations: {
          'egregon.ai/sync-wave': '1',
          'egregon.ai/show-in-ui': 'true',
          'egregon.ai/display-name': 'Admin',
        },
      },
      spec: {
        model: model,
        [if effort != null then 'effort']: effort,
        route: { kind: route_kind, name: route_name } + (if route_kind == 'Route' then { namespace: route_namespace } else {}),
        sandbox: { namespace: namespace, name: name },
        default_bucket: { kind: 'ClusterBucket', name: 'files' },
        prompts_selectors: owner.selectors.normal + {
          admin: { namespace: namespace, matchLabels: systemLabels, required: true },
        },
      },
    },
    {
      apiVersion: 'egregon.ai/v1alpha1',
      kind: 'ClusterAgentsGroup',
      metadata: { name: adminGroup, annotations: { 'egregon.ai/sync-wave': '0' } },
      spec: { agents: { admin: { kind: 'ClusterAgent', name: name } } },
    },
    k8s.clusterRoleBinding(name, 'egregon-workspace-admin', sa=null, namespace=null) {
      metadata+: { annotations: { 'egregon.ai/sync-wave': '1' } },
      subjects: [{ apiGroup: 'rbac.authorization.k8s.io', kind: 'Group', name: egregon.nativeClusterGroupName(workspace, adminGroup) }],
    },
  ]
