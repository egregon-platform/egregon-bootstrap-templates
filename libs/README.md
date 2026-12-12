# Bootstrap libraries

A self-contained subset of the libraries in `zefir01/ai-platform` at `8ac7bc581`:

- `k8s.libsonnet`: `cluster_role`, `role`, `roleBinding`, `clusterRoleBinding` from
  `infra/argo/libs/k8s.libsonnet`, expressed as methods with `::`.
- `egregon.libsonnet`: scoped `permission` and paired role/binding `grant` from
  `egregon-templates/libs/egregon.libsonnet`, plus bootstrap helpers including `clusterBucket`, `sandbox`, `agent` and `agentsGroup`. Use `nativeGroupName(workspace, namespace, name)` for an AgentsGroup or `nativeClusterGroupName(workspace, name)` for a ClusterAgentsGroup.

`protocolAdapter`, `template` and `parameters` (the closed string-argument schema of a Template) serve the ready consumer templates; `mcpController`, `mcp` and `mcpControllerRights` (the kcp rights an SDK McpController's ServiceAccount needs, plus `get` of its named Secrets) serve the database MCP templates; `envoy.libsonnet` holds their shared Envoy configuration and image pin.

No Argo config, external variables or files outside this repository are needed.
Only constructors required by the bootstrap resources are included.

`grant` returns a role and its binding. `namespace=null` selects cluster scope;
`principal_kind='Group'` binds a group instead of a user. The resource names and
verbs remain explicit in the template. `wave` and `binding_wave` use Egregon
annotations; the Kubernetes constructors' Argo wave option is not passed.

`clusterBucket` takes the presigned URL TTL, versioning status and object-lock
setting explicitly. It adds no lifecycle or expiration policy.

`egregon.kubeconfig(server, ca, workspace, namespace='default')` returns a kubeconfig object. Supply the installation’s HTTPS base URL (no trailing slash), public PEM CA and full Workspace path. Use `std.manifestJson` for the `config` key of a trusted ConfigMap, as in `admin-minimal`. The executor provides `/bin/sh`, `/usr/bin/jq` and the caller’s `EGREGON_RUNTIME_TOKEN_FILE`. No token is rendered and no permissions are granted.
