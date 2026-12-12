# The organization and project workspace

Use this when you need to understand an existing organization, set aside a working area, change its membership or find out why a setting reverted.

## Find a place for the work

Determine the scope. “We have a second product” doesn't necessarily mean a new organization. Teams, knowledge, connections and permissions can be separated within the Workspace. “Another colleague needs the assistant” often means one binding to an existing chat, not a second agent. First check whether the previous history can be shared.

Look only at the affected part of the organization. Start with the available catalogues:

```sh
egregon static/ListNamespaces --args '{}'
egregon static/ListAgents --args '{"namespace":"support"}'
egregon static/ListClusterAgents --args '{}'
```

Substitute the relevant namespace. When completeness matters, follow `next_cursor` with the same operation and filters and check `complete`. An empty catalogue within your permissions is not proof that no resources exist. Don't download the contents of all ConfigMaps, Secrets and chats just to get acquainted.

## Direct access to the Workspace API

Each Workspace has a Kubernetes-compatible API. Use it to manage organization resources independently of the available MCP commands and template parameters. Run `kubectl` without additional connection options. `$HOME/.kube/config` already contains your Workspace address and trusted CA. When connecting, `kubectl` uses `exec` to read your rotating token from the file named by `EGREGON_RUNTIME_TOKEN_FILE`. Don't copy the token. If the file isn't mounted or the address doesn't match the organization, report an Admin configuration problem. Don't substitute human or physical cluster credentials.

Example checks for connectivity and access to the `support/orders-guide` Run:

```sh
kubectl config current-context
kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}'
kubectl auth whoami
kubectl auth can-i patch templateruns.egregon.ai/orders-guide -n support
kubectl api-resources --api-group=egregon.ai
kubectl -n support get agents.egregon.ai,templateruns.egregon.ai
kubectl get clustertemplateruns.egregon.ai
```

`auth whoami` shows the identity you use to contact the API and the groups you belong to. `auth can-i` checks permission for an action, not the validity of a specific change. Substitute your action, resource, name and namespace.

Check `metadata.uid`, `ownerReferences`, management labels and the associated Run. Who defines the desired state: the organization controller, a shared Git source, a particular Run or the user? Who else depends on the object? Change the relevant field on the resource, in the Run parameters or in the template source according to who maintains the value. Before writing, check the schema and material differences and use server-side dry-run where supported. After writing, verify the actual result after synchronization. Don't apply a full object copied from `get` over someone else's fields.

## Design the workspace around the result

For support, this might be `support`: one visible assistant, a chat operator role, ticket read access, reply policies and a restricted document area. Shared models and corporate systems have their own owners. Reference them instead of recreating them for each shift. A new department does not automatically inherit all existing connections.

Prepare a project template for related resources (`template-authoring`). For a standalone namespace, declare `apiVersion: v1`, `kind: Namespace` and `metadata.name` in the Workspace. Creating the namespace doesn't grant employee permissions, isolate an external account or create agents. Agree on who will manage shared resources after installation. Separate long-lived data from temporary teams.

At handoff, tell people where to open the workspace, who can use it, how to assign a first task and what is still disconnected. When closing it, first stop incoming work and decide what happens to data and dependent Runs. Don't delete a namespace as a shortcut for removing one project.

References: `guides/organization/management`, `reference/tools/resource-catalogues`, `reference/common/resource-fields`.
