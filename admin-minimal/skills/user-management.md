# People, groups and access

For “give access,” establish the recipient, specific action and resource. Reading history, sending messages, changing a model and managing permissions are different actions. If someone needs answers from an assistant, consider what they will be able to ask it to do as well.

## Giving a new person access to the organization

**A person has one Egregon sign-in account, with separate membership and permissions in each organization.** Registration does not add them to the company. A `User` adds them to the organization. You grant access to specific chats and operations through RBAC.

For example, a manager asks: “Add Alice to our organization and let her work with orders through the support chat.” Confirm the exact address for her account and which chat they mean. Verify that the manager can authorize this access. If asked only to add an employee, don't invent a job title or permissions.

### 1. Explain registration to Alice

If Alice cannot yet access your chats, give the requester a message to forward. Specify the sign-in address for this installation. For example, for cloud Egregon:

> Open https://app.egregon.ai and sign up with your work address. Verify your email using the message you receive. If you already have an Egregon account, use it. You do not need to create an organization, configure a model or provide payment details. Tell me only the email address you use to sign in. Do not forward your password, codes or the link in the email to anyone.

Creating a `User` does not register an account or send an invitation. Don't expect an organization email to arrive. Tell the requester when Alice can sign in.

### 2. Add the member to the correct Workspace

Check the current organization and search by login, not display name:

```sh
kubectl config current-context
kubectl get users.egregon.ai -o custom-columns=NAME:.metadata.name,LOGIN:.spec.username,ENABLED:.spec.enabled
```

If a record exists, use it. If disabled, find out why and agree on reactivation: previous role bindings may grant access again. Do not change another person's login. If no record exists, choose an unused name and add the `User` to the organization's permanent configuration. This resource **has no namespace**. Don't tie it to a temporary project Run. Closing the project should not remove a person from the organization. Keep personal addresses out of public templates.

```yaml
apiVersion: egregon.ai/v1alpha1
kind: User
metadata: {name: alice}
spec: {enabled: true, username: alice@example.org}
```

For ongoing management, apply the declaration through a `ClusterTemplateRun`. If creating the record directly via the Workspace API, save the YAML in `alice.yaml` and run `kubectl create -f alice.yaml`. Use one management method, not a second copy. Don't set the organization creator's `authentication.subject_id` or manage someone's personal UI language preference through the template.

### 3. Wait for confirmed membership

The Tenant-controller uses the exact `spec.username` to find an active account with verified email, links it to the `User` and adds it to the organization. Check the result after synchronization:

```sh
kubectl get users.egregon.ai alice -o yaml
kubectl get users.egregon.ai alice -o jsonpath='{.status.principal}{"\n"}'
```

Proceed to permissions when `spec.enabled: true`, `status.observed_generation` matches `metadata.generation`, `Ready=True` has reason `MembershipReady` and `status.principal` is populated. A stored principal alone is not enough.

- `IdentityNotFound` — verify the address with Alice and ask whether she completed registration. `IdentityNotVerified` — ask her to verify her email. `IdentityDisabled` — account access needs to be restored in the sign-in system.
- `DuplicateIdentity` — find the existing `User`, including disabled records or those being deleted. `IdentityMismatch` — this record is tied to another identity. Don't rebind it.
- `MembershipUnknown` or `KeycloakUnavailable` — membership is not confirmed yet. Investigate the cause and read the status again. An extra role will not help.

### 4. Give Alice access to the orders chat

First check whether an existing role fits. For a new rule in `support`, separate permitted actions from who can perform them:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {namespace: support, name: ask-orders}
rules:
  - apiGroups: [egregon.ai]
    resources: [agents]
    resourceNames: [orders]
    verbs: [get, watch]
  - apiGroups: [egregon.ai]
    resources: [agents/chat]
    resourceNames: [orders]
    verbs: [get, watch, send]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {namespace: support, name: alice-ask-orders}
roleRef: {apiGroup: rbac.authorization.k8s.io, kind: Role, name: ask-orders}
subjects:
  - {apiGroup: rbac.authorization.k8s.io, kind: User, name: '<User.status.principal>'}
```

Set `subjects[].name` to the exact `status.principal` from step 3, not `alice`, her email or the resource UID. Get the value first, then add the binding to configuration. `<User.status.principal>` will not be substituted automatically. If a suitable role exists, add only the binding. Apply the changes and check all of Alice's effective permissions, including those shared by organization members. Granting access to a shared chat can expose earlier conversations. Use a separate space for private work. For a ClusterAgent, grant permissions on the corresponding cluster-scoped resources. A RoleBinding referencing a ClusterRole applies only to its namespaced permissions within that namespace.

### 5. Explain how to sign in and verify the result

Tell the requester what is configured. Give Alice the exact organization name and chat path. For example:

> If you're already signed in, sign out of Egregon and sign back in using the same address. Choose the “Store” organization and open `support` → `orders`. Check that you can see the chat and send a message.

- **Organization missing from the list:** check the account Alice used and membership in this exact Workspace. An old session may not yet reflect new membership. Don't grant administrator rights to fix sign-in.
- **Organization visible but chat missing or read-only:** check the actual principal, namespace, agent name, UI visibility and permissions on `agents` and `agents/chat`. Normal Web UI sign-in does not require direct human access to the Workspace API.
- **Chat works:** verify that Alice didn't receive extra permissions, such as changing the model. Your own access as Admin proves nothing about Alice's permissions. If she hasn't checked sign-in, say so.

## Agent permissions

An `AgentsGroup` groups Agents in one namespace. A `ClusterAgentsGroup` supports ClusterAgents and mixed membership. Bind `kind: Group` using the group's published `status.native_group_name`, not a display alias. In templates use the verified name constructor for the installed version. If the version doesn't support a native group, that's a blocker. Don't invent a name or replace the group with a binding to a service account.

Check explicit references **and** selectors: who could change a label and join the group? Likewise check who can edit agent instructions and models. Don't use the administrator group as a departmental mailing list.

## Events and revocation

For targeted approvals, check `User.spec.events_agent_ref`: it contains the `namespace` and `name` of an existing Agent. Verify the recipient, the person's access to that chat, its readership and the ability to deliver messages. If Events is not configured, discuss a suitable dedicated chat and prepare the agent and permissions before setting the reference. Changing the reference does not transfer old messages. See `a2ui`.

Permissions add up. For revocation, find other bindings, group permissions and external access. Remove the specific grant, not the whole department's role. When an employee leaves, account for their active Runs and access paths. Check the actual permission for the relevant identity and action using an available authorization check, allowing for membership refresh time. Don't promise immediate revocation of every previously issued session.

References: `guides/security/rbac`, `guides/organization/management`, `reference/resources/user`, `reference/resources/cluster-agents-group`.
