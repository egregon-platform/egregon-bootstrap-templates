# Declarative configuration without unnecessary code

Apply this skill to every Egregon template you create, change or review.

## The central principle of Jsonnet

**Write declarative configuration optimized with imperative constructs, not the other way around.**

The source itself must be declarative, not just the rendered output. On opening `main.jsonnet`, a reader should see which agents belong to the team, where they work, what instructions they receive, what they connect to and what they can do. If they see a team-building algorithm and have to execute it in their head, you wrote a program that prints configuration. Even if the JSON it produces is flawless.

Start by asking “What should exist here?” Declare those resources and relationships directly, using existing constructors. Then look for what gets in the way of reading the declaration: repeated boilerplate, one name that must change consistently in five places, dozens of identical instances. Apply Jsonnet's features to those points. If the declaration is already clear, leave it alone.

**Reduce repeated mechanics. Keep decisions explicit.** Two identical values may represent different decisions, and two different fields may express one relationship. An analyst and an operator using the same model today doesn't mean that switching the analyst's model should also switch the operator's. But the Sandbox name and the Agent's reference to it must match: define that name once.

## What belongs in code

- **`local`** — name a meaningful concept or nontrivial calculation. Instead of `local disk = '5Gi'` for a single call, write `storage='5Gi'` directly in the Sandbox declaration. A chain of aliases sends the reader far from the resource to find the value.
- **Function or library constructor** — remove repetitive mechanics. For instance, `grant` builds a matching Role and RoleBinding. The call still shows who gets which permissions and where. Don't make readers look inside `setupTeam` to find that out.
- **`for`** — repeat one declaration over an actual list of similar instances. Don't put disparate resources into a table just to loop over it immediately. Sharing a `kind` does not imply a shared purpose.
- **`if`** — place a genuine choice next to what it changes. Don't make every required resource optional. If a loop over specialists has to select each one's route, prompt and permissions by name, declare the specialists separately.
- **Object composition** — make a resource's difference from a common declaration visible. For example, `base + { metadata: { labels: labels } }` replaces all of `metadata` and loses the resource name. To add labels while keeping the existing ones, use `base + { metadata+: { labels+: labels } }`. Don't hide effective permissions or disk settings in a chain of `defaults + profile + overrides + patch`.

## Example 1. Two different roles, two declarations

Analysts read tickets. Operators can also send replies. A poor design makes readers inspect a profile handler, a role table and merge logic to find out who can reply. This is an illustrative counterexample, not a platform API:

```jsonnet
local roles = [
  { id: 'analyst', level: 1 },
  { id: 'operator', level: 2 },
];
access.render(roles, profiles, defaults, overrides)
```

Better: two meaningful grants. This example uses `grant` and `permission` from `egregon-platform/egregon-bootstrap-templates/libs/egregon.libsonnet`. The example repository contains the library at the path shown and the caller has determined both native group names. `read_ticket` and `send_reply` illustrate a specific Mcp contract, not built-in functions.

```jsonnet
local e = import 'libs/egregon.libsonnet';
function(analysts, operators)
  e.grant('ticket-read', 'support', analysts, [
    e.permission(['mcps'], ['tickets'], ['get', 'read_ticket']),
  ], principal_kind='Group') +
  e.grant('ticket-reply', 'support', operators, [
    e.permission(['mcps'], ['tickets'], ['get', 'read_ticket', 'send_reply']),
  ], principal_kind='Group')
```

The tool name is repeated, but it's clear that only the second grant allows replies. Don't hide that distinction in `level >= 2`. The constructor already creates a role and its binding. Don't write a wrapper just to reorder arguments.

## Example 2. The same roles at every branch, one loop

Now the organization has twenty branch offices. Each has its own namespace, `tickets` Mcp, analysts and operators groups. The policy is the same across offices. The organization configuration already contains the list of branches. Here `for` simplifies the declaration:

```jsonnet
local e = import 'libs/egregon.libsonnet';
function(branches)
  std.flattenArrays([
    e.grant('ticket-read', branch.namespace, branch.analysts, [
      e.permission(['mcps'], ['tickets'], ['get', 'read_ticket']),
    ], principal_kind='Group') +
    e.grant('ticket-reply', branch.namespace, branch.operators, [
      e.permission(['mcps'], ['tickets'], ['get', 'read_ticket', 'send_reply']),
    ], principal_kind='Group')
    for branch in branches
  ])
```

Compare two changes. A new branch opens: add an entry to `branches`, don't copy permissions. The policy changes for all operators: edit the second declaration, don't visit every branch. The loop only determines the number of instances. Both roles are still readable side by side, and `std.flattenArrays` simply combines the resulting resource arrays into one.

## Example 3. One relationship, one name

Poor design: a single assistant's configuration includes `enableAgent`, `enableSandbox`, `enableRole`, `useDefaultPrompts`, three naming modes and independent `sandboxName` and `agentSandboxName` fields. The components are always needed together and the names must always match. You can express dozens of meaningless combinations and then write checks to prohibit them.

Better: in the function below, the owner chooses the instance and disk size. The source provides installation settings. The name is defined once, the image is visible where the environment is created and the role text lives in Markdown.

```jsonnet
local e = import 'libs/egregon.libsonnet';
local ns = 'support';
function(instance, storage)
  local name = 'orders-' + instance;
  [e.sandbox(name, ns, std.extVar('sandbox_image'), storage=storage)] +
  e.agent(name, ns,
          model=std.extVar('orders_model'),
          route={ kind: 'Route', namespace: ns, name: 'models' },
          sandbox_name=name,
          prompts={ 'role.md': importstr 'prompts/orders.md' },
          annotations={ 'egregon.ai/show-in-ui': 'true' })
```

This fragment assumes the library, prompt file, external variables, route and shared `files` exist. It omits permissions and the connection to the order system. If everyone uses the same disk size, remove that argument too. If storage choices affect data retention, keep the choice visible.

## Do you need a parameter or an `assert`?

**Before adding a parameter or writing an `assert`, find out where the value comes from.** Look at the call site. If it's a variable, trace it to the source. Who sets it, who changes it and what could actually go wrong?

### Do you need a parameter?

- Does someone outside your code supply the value? For example, the owner chooses the disk size at launch and the installation supplies the Sandbox image.
- Does the value change frequently and independently of the rest of the declaration? For example, the team regularly changes the operator's model.
- Must the value change consistently in several places? For example, renaming the Sandbox must also change the Agent's reference to it.

If the answer to all three is no, **do not introduce a parameter**. Write the value directly in the declaration. The possibility of changing it someday does not justify complicating every call.

If the answer is yes, choose the simplest place to make the change. In example 3 the owner chooses `storage`, the installation already supplies `sandbox_image` and `local name` is enough to keep the name consistent. You don't need to expose all three as launch parameters. Compute derived values from their source. Declare required components unconditionally.

### Do you need an `assert`?

**Who could pass an incorrect value here, and how?** If you control all the calls and your own code supplies the value, you don't need an `assert`. If your code just passes user input along, the user is the source.

In example 3 you could accept two names and check `assert sandboxName == agentSandboxName`. But why give the caller a way to make them disagree? Pass the same `name` in both places. That removes both the extra parameter and the reason for the check.

For external inputs, check what the public parameter schema already validates. Don't duplicate it in Jsonnet. Add an `assert` only if you can name a realistic invalid input that would pass the existing checks and explain what it would break. For instance, if a person maintains the branch list in example 2, two branches sharing a namespace would produce identically named roles and bindings. If your code builds that list from unique namespace keys, there is no reason to check uniqueness again.

This rule concerns checks inside a template. It does not replace authorization checks, safe handling of external input or verification of rendered output.

## Where the library boundary belongs

First look for a suitable existing constructor. Keep a one-team detail next to that team. Put a recurring project technique in the project's local library. Only move genuinely cross-project solutions to a shared library. Declare library methods with `::` so they don't appear in rendered resources.

## Checking the result

During review, mentally change one rule: “Now only a senior operator can reply.” Does the source show where to make that change and who will be affected? If answering requires understanding a generator's internals, simplify the source. The goal is not the fewest lines.

When simplifying, compare the rendered objects before and after with identical inputs. An unexpected change to a name, selector, permissions, application order, disk or deletion policy is a behavioral change, even if the source became shorter.
