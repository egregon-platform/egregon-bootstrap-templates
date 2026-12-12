# Connecting or creating an MCP tool

Start with an action you can entrust to the agent. “Show ticket status” is a good narrow interface. “Run any query as administrator” grants disproportionate authority. If a suitable function already exists, check its help and permissions instead of creating another service.

## Choosing an approach

1. If the system exposes MCP over a supported HTTP transport, use the existing HTTP MCP adapter and the permitted subset of its catalogue.
2. For a custom operation over an API or database, find an existing interface or prepare an implementation using the supported SDK. Define inputs, results, permitted side effects, errors and retry behavior after a disconnect. `Discover` describes available operations. `Invoke` performs the agreed action. Declaring a new function name is not enough.
3. If a third-party process must run alongside the facade, check the McpController's `upstream` support. Neighboring containers and all Mcps served by that controller share a network boundary. Separate controllers when isolation requirements differ.

`McpController` describes how to host the implementation: image, startup, files, resources, networking and checks. `Mcp` defines a connection and published interface. Before creating a controller, see whether an existing one will do. The controller needs its own service permissions for resources, the catalogue and strictly necessary Secrets. The agent does not inherit them.

For a permanent integration, declare the `Mcp` and permissions for its functions in a template. If it needs a dedicated `McpController`, describe its placement, network policy and service permissions as well. Reference shared controllers rather than duplicating them in each project.

## Connecting an existing server

Assume an HTTP controller `integrations/http-mcp` already has access to the destination and the relevant Secret. For a server that actually provides `get_issue` and `search_issues`, the declaration could look like this:

```yaml
apiVersion: egregon.ai/v1alpha1
kind: Mcp
metadata: {namespace: integrations, name: issues}
spec:
  controller_ref: {namespace: integrations, name: http-mcp}
  url: https://issues.example.org/mcp
  default_secret_name: issues-headers
  allow_secret_override: false
  tools_whitelist: [get_issue, search_issues]
```

Replace the example address. Check the Secret format against the implementation. If the system needs OAuth, use its normal authorization flow and managed output rather than passing token contents as arguments.

## Grant access to the tool and the skill separately

Suppose agents in `support/issue-readers` answer questions about known issue numbers. The service publishes both lookup and search, but this group does not need search. **`tools_whitelist` determines what the Mcp offers. RBAC determines who can call each function.** Skill text does not restrict calls.

Check `AgentsGroup` membership, including selectors, and its `status.native_group_name`. Here the group already exists, `workspace` is the full Workspace path from the installation configuration and the library comes from `egregon-platform/egregon-bootstrap-templates`. Declare two Role and RoleBinding pairs in the template:

```jsonnet
local e = import 'libs/egregon.libsonnet';
local readers = e.nativeGroupName(std.extVar('workspace'), 'support', 'issue-readers');

e.grant('support-issue-readers', 'integrations', readers, [
  e.permission(['mcps'], ['issues'], ['get', 'get_issue']),
], principal_kind='Group') +
e.grant('read-issue-guide', 'support', readers, [{
  apiGroups: [''], resources: ['configmaps'],
  resourceNames: ['issue-guide'], verbs: ['get'],
}], principal_kind='Group')
```

- In `integrations`, where the **tool** lives, `get` allows access to the `issues` catalogue and `get_issue` to one function. This role does not grant `search_issues`, permission to modify the Mcp or access to `issues-headers`. For a `ClusterMcp`, use rules on `clustermcps` with a Workspace-level binding.
- In `support`, where the **instructions** live, the group gets `get` only on ConfigMap `issue-guide`. For the skills catalogue, also check `get`, `list_skills` and `read_skill` on `clustermcps/skills`. Normally `tenant-defaults` already grants them. Don't duplicate existing bindings.

Declaring both pairs in one Run requires a `ClusterTemplateRun` because the resources span namespaces. If another team manages `integrations`, agree on the binding in their namespace with them. Don't expand the grant's scope for installation convenience.

`resourceNames: [issues]` restricts the choice of Mcp, **not the issue numbers**. If the agent may only read issues for its own department, enforce that in the service or use a connection with appropriate permissions. Do not rely on “don't open other people's issues.”

## Handing over the tool

Publish a short skill `support/issue-guide/lookup-issue`: when to use it, full function address, where to find the number, how to interpret the result and when to ask a person. On denial the agent should report which action it lacks, without asking for a key or administrator rights.

From the recipient's context, check that it can read the skill, see `egregon help mcp/integrations/issues/get_issue` and retrieve a permitted issue. Separately verify it cannot call `search_issues` or read the Secret. Inspect effective permissions including all groups and bindings; **do not read the Secret or perform the prohibited operation**. If excess access already exists, trace its source. Adding a narrow role does not revoke a broad one. Distinguish an RBAC denial from a missing service or function and an upstream refusal. Before a write, determine how to check its outcome after a timeout.

For the reverse direction, giving an external application access **to** Egregon, study `ExternalClient`. Do not give the application Admin's token.

References: `guides/security/rbac`, `guides/tools/skills`, `guides/integrations/custom-mcp`, `guides/integrations/oauth`, `guides/integrations/external-client`, `reference/resources/mcp-controller`, `reference/resources/mcp`.
