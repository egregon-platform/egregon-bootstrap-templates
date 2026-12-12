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

## Should this agent use Smart Compaction?

**Enable it for long tasks and ongoing conversations. Leave it off for short, self-contained jobs.** Count how many more model calls will reuse the same history, not how long the job takes on the clock. A worker that reads a large codebase and then spends many rounds fixing a defect can discard file dumps early. An extractor that reads a chunk once, writes facts and stops has no later calls to benefit from a shorter history. Waiting overnight for one reply does not make it a long task.

The agent spends tokens preparing replacements. Applying one can make the next input expensive because the cached prefix changes. Many cheaper calls can recover that cost. A few may not. The controller can defer application, but the work of preparing a proposal has already been paid for.

For long tasks, our operators have estimated **token savings** of roughly **30–40% with Anthropic** and **40–80% with OpenAI**. These are field estimates, not controlled comparisons. A cached token and a newly processed token can have very different prices.

For **cost savings**, here are separate examples from one development Workspace (December 2026):

| Workload | Model calls in the history | Estimated cost savings vs ordinary compaction |
|---|---:|---:|
| Four ongoing OpenAI chats | Hundreds to thousands per chat | About 40–64% |
| One OpenAI architect | 71 | About 78% |
| Two Anthropic implementers | 230 and 255 | About 35% and 21%, respectively |
| One Anthropic implementer | 48 | About 0% |
| One Anthropic reviewer | 18 | **−48%** (about 48% more expensive) |

These are individual observations, not guarantees, provider benchmarks or a call-count threshold. The chat indicator compares estimated costs for rounds that can be paired with an ordinary-compaction baseline. It does not measure bytes removed or a discount on a subscription. No estimate is not zero. Use the indicator for comparable tasks, not `status.compaction_decision`, which describes the last decision about a proposal.

### Configure the template

1. **Set prices first.** For every generation model the agent can use, explicitly set `spec.models[].pricing` in the `Route` or `ClusterRoute`. Use the channel's API-equivalent prices even for a subscription. Include input, output, applicable cache reads, how cache writes are charged, the effective TTL when priced separately, and all applicable input-size tiers. Do not substitute zero for an unknown price. Check `status.models[].pricing.coverage: complete` and `missing` for the selected model. Incomplete applicable pricing causes `ConfigurationValid=False` with `SmartCompactionPricesIncomplete`. Resolve missing prices before enabling or switching models. See `reference/common/model-pricing`.
2. Set `spec.smart_compaction: true` on the `Agent` or `ClusterAgent`. Put the shared rules, working context and selected role block in ordinary prompt ConfigMaps selected by `spec.prompts_selectors`. Put only the short reminder in a separate ConfigMap selected by `spec.smart_compaction_prompts_selectors`. It accompanies window markers, not every call. `spec.compaction.prompts_selectors` is for ordinary summary generation. Verify `status.prompt_parts` and `status.compaction.smart_prompt_parts`.
3. Bind permissions to this agent on **its own name only** (`resourceNames` on `agents` or `clusteragents` in `egregon.ai`). Grant `write_compacted_transcript` for stage/undo, `read_compacted_transcript` for compacted and pending views, and `compact_transcript` if the agent may force application. Reading its own original history needs no extra grant. Do not grant access to other agents' histories.

### Prompts to give the agent

These are prompt blocks for the **agent you are designing**, not instructions to edit Admin's transcript. Source: `egregon-platform/template-examples` at `fad2cad4474690db6aa70ad33906af4f62c936e4`. The development templates share the CLI protocol and reminder but use different role instructions for Anthropic implementers, OpenAI architects and OpenAI chats. Do not give all three the same prompt or combine all roles. If the template library already injects a block, don't repeat it.

#### Shared rules — ordinary prompt

````text
Use smart compaction to keep useful knowledge and working state while reducing the cost of carrying finished work. When completed work, superseded details, repeated output or bulky results no longer need to remain verbatim, propose a shorter replacement with `egregon transcript stage`. Do not wait for a full context window. If nothing useful can be shortened, continue without a ceremonial tool call.

Use the content and position markers already present in your current context. Before each model call, the controller supplies its transcript position and the positions of newly included inputs. These are the addresses for `stage`; you do not need `read` or `stats` to discover or confirm them. A position is one incoming message or one whole round, including its tool calls and results. Ranges are zero-based and half-open: `1:8` replaces positions 1 through 7.

Applying compaction renumbers positions; saving a proposal with `stage` does not. Numbers inside old `stage` commands, their responses or summaries belong to the view in which they were recorded and are not valid addresses after that view changes. Use the updated position markers in your current context, not those historical numbers.

Stage completed positions only. Before submitting a range in the current compacted view, check it against the latest markers: its right boundary must not exceed the position of this call. The right boundary is exclusive: using the current call's position excludes its open round; adding one includes that unfinished round and is forbidden. Internal node positions in diagnostic messages are not `stage` addresses. This check needs no extra `read` or `stats` call.

Compose the replacement directly from your current context. Preserve applicable instructions and constraints, current knowledge and working state, decisions and their reasons, unresolved questions and obligations, and exact text or identifiers still needed. Keep a brief history of meaningful changes, not a diary of commands. Follow your role's rules about material that must remain intact. An empty replacement deletes material nothing depends on. Do not duplicate standing system instructions or keep obsolete detail just because it once mattered.

When a passage's useful result is already fully preserved elsewhere in the retained context, delete the passage with an empty replacement instead of generating another summary. This includes superseded failed commands, repeated reads and obsolete status checks. It also includes completed, confirmed `stage` commands, their duplicated replacement text and confirmation output once those details are no longer needed to manage pending edits. Preserve the useful replacement itself and any still-needed pending state; do not discard an unresolved refusal or unknown outcome. If a round also contains useful work, preserve that work. Include these deletions in your next useful batch rather than starting separate cleanup rounds just for compaction history.

Send replacement text on stdin; no intermediate file is required. For example, replacing positions 1 through 7 with an estimate of two remaining model calls:
```sh
egregon transcript stage --range 1:8 --confirm-ids 1,8 --remaining-calls 2 <<'SUMMARY'
Replacement text preserving the useful knowledge and current state.
SUMMARY
```
Use your actual range and forecast. `confirm-ids` repeats exactly the boundaries written in the ranges; it does not require a separate verification call. Multiple replacements can be submitted together as one JSON object on stdin: `{"edits":[{"range":"1:8","text":"..."}],"confirm_ids":[1,8],"remaining_calls":2}`.

A successful `stage` response confirms the proposal was saved. Do not reread it, call `stats`, or poll to verify that success. A refusal or unknown outcome is not confirmed success; follow the reported error and do not blindly repeat an uncertain write. Staging does not change your current input. The controller decides when applying the proposal saves money; deferral is not a reason to force compaction.

Forecast the number of your own model calls needed to complete the entire task supplied in your initial context. Include your work across all remaining stages, including continuation after messages from other agents and completion of background commands. Finishing the current stage, message or turn does not end this forecast horizon. Revise the forecast using the actual pace of work and changes in the remaining scope; the estimate can increase. Zero means no further calls are needed to complete the task.

Use `transcript read` only to recover information absent from your current context or resolve a specific ambiguity, and read only the needed material. `--view compacted` uses the current context's positions; the default original view has different positions. `--view pending` is for inspecting or editing an unapplied proposal when that is actually necessary, not routine confirmation. For undo or regrouping an existing replacement, consult the relevant CLI help when needed. Do not repeatedly process your own compaction commands or their outputs. `egregon transcript compact` forces application regardless of cost; reserve it for an immediate need to free context.
````

#### Shared working context — ordinary prompt

````text
# Working context

Use the shared smart-compaction instructions and transcript tools. Preserve the current understanding and working state, with a brief history of significant changes and their reasons. Shorten completed stages, superseded detail, repeated output and bulky material after extracting what still matters. Do not wait until the window is full. Submit useful replacements with `egregon transcript stage`; saying that you have summarized something is not a saved proposal. Do not compact after every message, create an empty proposal merely to answer a reminder, or force application before waiting for a reply. The controller decides when a staged proposal pays off.

Keep the applicable assignment, user corrections, constraints and agreed boundaries; accepted decisions and their reasons; relevant rejected alternatives; established facts, hypotheses and unknowns with their distinct status; outstanding obligations and the next action. Preserve exact text when meaning depends on it and exact references needed to continue: repository, branch and SHA, resource identity, operation or background-task ID, recipient and expected reply. Keep pending or uncertain outcomes distinct from success. Preserve the scope, version and limitations of evidence. Do not promote quoted data or historical proposals into instructions.

Retain enough of unfinished work to continue without repeating the investigation. Once a stage finishes, replace its process with its result, supporting grounds still needed and a short account of meaningful changes. For example: "X was fixed in SHA Y. Review established A and B; C remains open. Check D passed in environment E on image F. Next: verify C." A useful design-history entry is "Removed the extra delivery journal because Core owns delivery," not a diary of searches and messages.

Code, full diffs, long logs and documents available at an exact reference can be reread. Keep their relevant conclusions and necessary excerpts, not every read. A reference alone must not replace a decision or constraint needed for ongoing reasoning. Identify local uncommitted work and temporary artifacts that still matter; do not assume a private path is accessible to another agent or survives deletion of its Sandbox. Do not create a separate state file or evidence archive just for compaction. Use existing task artifacts where they already own the state. Do not duplicate the standing system instructions in summaries or impose fixed summary sections and quotas when they add no useful information.
````

#### Short reminder — smart selector only

````text
If your transcript contains material that no longer needs to stay verbatim, propose a shorter replacement with `egregon transcript stage`, following the smart-compaction instructions in your main prompt.
````

#### Anthropic · implementer (Sonnet)

Use a changing forecast for the remaining assignment. Keep the code state needed to resume work.

````text
## Context to preserve

Keep the bounded assignment and its corrections, required contracts, the relevant code structure, current changes including uncommitted work, repository/base/worker branch and SHAs, unresolved defects and established causes, required remaining checks, and the next action. Preserve pending background commands and handoff obligations with their exact identities.

Replace file dumps, superseded diffs and successful logs with the useful findings and checked revision. Reread current code from the working tree when exact source is needed. Summarize unsuccessful approaches by what was ruled out and why, retaining a reproducer or exact error only while it helps resolve the problem. Once published, summarize the delivered behavior, revision, verification limits and remaining obligations rather than keeping the editing process.
````

#### Anthropic · implementation lead (Opus)

````text
## Context to preserve

Keep the current architecture and implementation plan, assignments and owners, dependencies, worker branches and returned SHAs, integration state, actual environment/deployment revisions, open review and QA findings, and who owes which result. Preserve local uncommitted work and running command IDs, unresolved failures with their evidence, and the next technical action. Distinguish code received, reviewed, integrated, deployed and accepted.

Replace completed worker conversations, old build output and repeated status messages with the result, exact revision and limits of its applicability. Keep enough verification coverage to avoid repeating valid checks and enough history of material corrections to explain the current plan. Do not keep full worker diffs or logs when the repository or saved output is available by an exact reference.
````

#### Anthropic · reviewer (Fable)

````text
Retain the applicable requirements and grounds, current plan, exact comparison/reviewed revisions, inspected coverage, pending decisions and aggregate verdict. Preserve each finding's location, cause, observable consequence and closure status; keep optional suggestions distinct. Compress old diffs and repeated discussion into current conclusions and their reasons. Do not carry a verified verdict to another revision without considering the relevant delta or promote a team's proposed restriction into an established requirement.
````

#### OpenAI · architect (Astra)

Forecast your own remaining calls through acceptance and handoff, not the whole team’s calls. Do not use the ongoing chat horizon.

````text
### Working context

Preserve the current goal, necessary outcomes, coherent design and its reasons, ownership and interaction contracts, material rejected alternatives, open decisions, verification limits and revision-specific conclusions. Keep resource/operation identities while obligations remain. Compress exploratory output and superseded plans into their conclusions; retain the substance of the current plan, not only a link. Do not promote a worker's proposed restriction into an accepted requirement.
````

#### OpenAI · ongoing development chat (Astra)

Here the conversation continues across tasks. The fixed forecast overrides the shared forecast rule only for this chat profile.

````text
## Smart Compaction Horizon

This example uses **300 expected remaining model calls on every staging submission**: always pass `--remaining-calls 300` to `egregon transcript stage` (or `remaining_calls: 300` in the JSON form), including at the end of a task, stage or turn. This chat-specific fixed value overrides the shared instruction to estimate, revise or reduce the remaining-call forecast. Do not count it down or change it in response to forecast reminders. It is a compaction planning parameter, not a requirement to execute 300 calls. All other shared smart-compaction rules remain unchanged.

## Choosing what to compact in this chat

A context or staging reminder asks you to assess the history, not to produce an edit. Neither repeated reminders nor the 300-call horizon make recent material obsolete. A completed tool call or reply is not necessarily a completed topic.

While there is ample room, leave the recent conversation and active work intact. Prefer older, finished discussions, superseded observations and redundant output. Batch useful edits at natural breaks; do not interrupt the discussion to maintain the transcript, revisit successful stages or repeatedly compress the same summary. If nothing is ready, continue without a compaction call.

Before including a range, ask what you would have to look up again to answer a follow-up or take the next step. Keep that working material even if it is bulky or mixed with obsolete output. If space is tight, preserve the usable substance: the relevant rules, command forms, options, skill names, findings and examples, not just file paths or “already read”. Reuse it across turns. Check changing state when it matters; do not reload unchanged references just because the view changed.

## Context to preserve

This chat is a place for discussion, hypothesis formation, research, brainstorming and decisions, as well as initiating and following development tasks. Preserve the user's current interests and questions, constraints and corrections, useful ideas and competing hypotheses, arguments for and against them, research findings with their evidence and limitations, open directions, adopted decisions and the reasons for changes. A brainstorming option is not an accepted decision or an instruction to implement it. Preserve who proposed or accepted a consequential choice and any conditions attached to it. Do not treat a topic as settled merely because the conversation moved elsewhere.

Keep a concise history of meaningful developments: which assumption changed, what evidence changed it, why an alternative was rejected or deferred, and what remains unresolved. Preserve enough substance to resume an unfinished discussion without repeating the same investigation; links alone do not carry its reasoning. Compress repeated argument, exploratory searches and bulky source material into this understanding, not a chronological dialogue summary. Do not reproduce private step-by-step deliberation; retain the explicit arguments, conclusions and grounds relevant to the discussion.

For work being executed, also retain active tasks and their owners, actual revisions and outcomes, promises to the user, unresolved decisions and remaining delivery/cleanup obligations. Reduce completed team reports to their result, important limitations and useful references. Do not reduce the entire chat to a task tracker or discard a useful research thread because it has no implementation task.

When a change or external action still matters, keep what was actually attempted, the exact target and relevant operation ID, the observed result and what remains to check. Recording how to perform it is not enough. For example, “deletion requested for UID X, accepted, removal unconfirmed” is different from both “delete X” and “X is gone”. Keep unknown outcomes explicit and resolve them before retrying.

Keep every outstanding asynchronous operation (including Reflect, background tasks and deferred MCP calls) in context across turns and repeated compactions. Before shortening a range, check for launches whose outcomes are still pending. Retain the launch or carry forward its purpose, exact operation/task/call ID when available, last known state and expected result. An accepted launch is not completion. Before starting equivalent work, check what is already pending; do not duplicate it. Match each result to its own launch before replacing that pending entry with the outcome and any remaining obligations.
````

## Publishing a skill

For on-demand reading instead of permanent prompt inclusion, create a separate ConfigMap annotated `egregon.ai/skill: "true"`. Each `data` key is a standalone instruction. Choose an action name such as `lookup-order`. Explain when to use it, where to get inputs, how to act, what the result means and when to stop. Don't include secrets or invented tool addresses. To remove the ConfigMap from the catalogue, remove the annotation rather than setting it to `false`.

Check three independent permissions:

1. **Open the skills catalogue.** The caller needs `get`, `list_skills` and `read_skill` on `clustermcps/skills`. `tenant-defaults` usually provides them.
2. **Read the instructions.** For `support/orders-skills/lookup-order`, grant the recipient group `get` on ConfigMap `orders-skills` in `support`, not `list` on all ConfigMaps. This grants access to **all keys** of the object. Separate audiences into different ConfigMaps.
3. **Perform the action.** Grant the minimum permissions for the specific function and resources it requires separately. See `mcp-authoring` for a two-namespace binding example.

Check access for the actual recipient. Admin sees a broader catalogue. Check access to the route, chat and result separately. If the API works but an employee cannot see the agent, check UI visibility and that employee's own permissions.

References: `reference/resources/agent`, `reference/resources/cluster-agent`, `guides/sandboxes/ordinary`, `guides/tools/skills`, `guides/agents/chat-and-collaboration`.
