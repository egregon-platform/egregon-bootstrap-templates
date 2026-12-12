# Creating an agent and its skills

Describe the task from the future user's point of view: “The operator provides an order number and gets a verified status and a draft reply.” This identifies the input, result, source of truth and action the agent must not take. If a new skill for an existing agent will do without extending trust or mixing histories, start there.

Define a permanent agent in a template along with instructions, skills, permission bindings and references to its environment and tools. If someone likes an assistant built manually as an experiment, first establish which history and files need to be kept. Don't delete a working agent to bring it under template management.

## Choose how the agent will work

- An `Agent` is a regular worker in a namespace. A `ClusterAgent` works at organization level, for example an administrator who needs to launch a `ClusterTemplateRun`. The kind itself grants no permissions. A ClusterAgent has no `metadata.namespace`; its Sandbox reference must include a namespace.
- A persistent chat keeps a conversation going. A passive chat lets people discuss things and call in an assistant. Use separate template instances for independent tasks and histories. A group neither replaces a worker nor merges conversations.
- Share a Sandbox only among mutually trusted participants. Separate agent directories do not isolate processes or networks. Different trust boundaries require separate Sandboxes, network rules and permissions. Working files without a persistent volume may disappear on container recreation. Publish the result for the person separately.

## Check secret access before creating an agent

Grant permission to use a particular adapter or call the required MCP function. Check not only the new role but also existing bindings, label-based groups and files in the Sandbox. If the agent could read secrets, do not create it without an explicit, unambiguous instruction from an authorized person followed by separate confirmation. The same applies to extending an existing agent's permissions. See `secrets`.

## Write instructions from the recipient's perspective

Specify the goal, available sources, meaning of important fields, permitted actions, when to ask a person and where to deliver the result. Don't refer to an Admin conversation the agent cannot see. Don't prescribe a script for every conversation. Example role text:

> Help operators investigate orders. Get the status from the order record and the return policy from the approved terms in effect on the purchase date. If they disagree, point out the discrepancy to the operator. Provide a short draft reply to the customer and separately note what needs clarification. The operator sends all external replies.

Explain specific calls in a separate skill: how to look up an order, distinguish statuses and interpret ambiguous results. The role need not list every API field. Give the agent a way to find the skill by its full name.

## Example resource relationships

This example assumes an existing `support/orders-work` Sandbox and `support/models` Route. Substitute a model from the catalogue and the agreed instructions. Configure permissions and the actual order lookup tool separately.

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  namespace: support
  name: orders-role
  labels: {instructions-for: orders}
data:
  role.md: |
    Draft order replies for the operator.
    Verify the status against the order record. Do not send the reply to the customer.
---
apiVersion: egregon.ai/v1alpha1
kind: Agent
metadata:
  namespace: support
  name: orders
  annotations: {egregon.ai/show-in-ui: 'true', egregon.ai/display-name: Orders}
spec:
  model: '<model on the route>'
  route: {kind: Route, namespace: support, name: models}
  sandbox: {name: orders-work}
  prompts_selectors:
    role:
      namespace: support
      matchLabels: {instructions-for: orders}
      required: true
```

Use separate precise selectors for managed text and owner settings. Restrict write access to matching ConfigMaps, including the ability to create new ones with the same labels. Check `status.prompt_parts` for the actual content selection and order. To publish files and forms, set `default_bucket` and check access to the required operations. Connect memory only when you know the sources, audience and purpose of retention.

## Publishing a skill

For on-demand reading instead of permanent prompt inclusion, create a separate ConfigMap annotated `egregon.ai/skill: "true"`. Each `data` key is a standalone instruction. Choose an action name such as `lookup-order`. Explain when to use it, where to get inputs, how to act, what the result means and when to stop. Don't include secrets or invented tool addresses. To remove the ConfigMap from the catalogue, remove the annotation rather than setting it to `false`.

Check three independent permissions:

1. **Open the skills catalogue.** The caller needs `get`, `list_skills` and `read_skill` on `clustermcps/skills`. `tenant-defaults` usually provides them.
2. **Read the instructions.** For `support/orders-skills/lookup-order`, grant the recipient group `get` on ConfigMap `orders-skills` in `support`, not `list` on all ConfigMaps. This grants access to **all keys** of the object. Separate audiences into different ConfigMaps.
3. **Perform the action.** Grant the minimum permissions for the specific function and resources it requires separately. See `mcp-authoring` for a two-namespace binding example.

Check access for the actual recipient. Admin sees a broader catalogue. Check access to the route, chat and result separately. If the API works but an employee cannot see the agent, check UI visibility and that employee's own permissions.

References: `reference/resources/agent`, `reference/resources/cluster-agent`, `guides/sandboxes/ordinary`, `guides/tools/skills`, `guides/agents/chat-and-collaboration`.
