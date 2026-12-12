# Creating your own Egregon template

Use this skill for lasting changes to the organization, even if nobody explicitly asked for a template. Consider who will maintain the result and how, not the number of resources. Read `declarative-configuration`. Write or change the template sources yourself, including templates the team will use to launch workers for future tasks.

## Decide what lives together

Use a concrete change to draw the boundary. When a task ends, its team may disappear, but the product chat and accepted decisions should remain. Removing one department should not remove the corporate Git connection. Reference shared resources. Don't give two Runs ownership of the same object.

| Question | How to decide |
|---|---|
| Where should the source be declared? | A namespaced `Template` or shared `ClusterTemplate`. Choose according to who maintains and reads the source. |
| Where will outputs appear? | For one namespace, use a `TemplateRun`. For multiple namespaces or organization-wide objects, use a `ClusterTemplateRun`. |
| Who creates the instance? | A User launches from the UI. An Agent using `invoke` is restricted to its own namespace and `TemplateRun`. A ClusterAgent can launch either kind with appropriate permissions. |
| What needs independent updates or deletion? | Only use a separate Run for an independent lifecycle. Importing is enough for source reuse. |

Both source kinds can serve both Run kinds. Consider the owner's lifetime. Don't put a one-off worker in charge of a permanent installation.

## Composition example: a Software Factory for a delivery project

First learn what the customer already has. Where does the product live? How is it built? Who owns releases? Where do requirements come from? Does the customer need a new product chat, or should the team take tasks from an existing system? Study the repository and project rules before proposing a structure. Don't replace the customer's development process with one from a demo.

Example **configuration** repository layout, not a list of mandatory files or a promise that a ready-made factory exists:

```text
delivery/
  main.jsonnet             # project members and relationships at a glance
  project.libsonnet        # decisions specific to this organization
  prompts/product.md       # product chat responsibilities and boundaries
  skills/release-policy.md # how changes are released here
  vendor/factory/          # reviewed version of the team's source
```

In `main.jsonnet`, declare the permanent chat, its instructions and the resources it uses. Integrate the factory through its actual library interface, passing project references and permitted routes. If the library returns an array of resources, add it to the other arrays. Do not launch a separate Run for every import. If the factory creates temporary teams per task, preserve their independent lifecycles.

Three ways to reuse sources:

- **Import within the repository.** Useful for your own teams. Use `import` for a library and `importstr` for Markdown. Don't include imported entry points again in the set of declarations to render.
- **Git submodule.** The parent repository pins the dependency commit. Verify permission to use the sources, the URL, renderer access to dependencies and actual recursive checkout. A successful local import from a previously prepared directory is not enough. To update, change the project commit reference and review the resulting changes.
- **Your own copy.** Useful when the organization deliberately changes the process. If the terms allow copying, retain provenance, version and license. You will need to bring over upstream fixes separately.

Treat `egregon-solutions` as a source of ready-made parts only after finding an accessible solution and reading its specific version. `template-examples` is educational material. Check actual permissions and dependencies before adapting anything. Don't copy administrator permissions from an example, developer addresses or model routes from another installation.

## A small custom template

Suppose each project needs its own ticket review instructions. The `support` namespace already has agents with access to the relevant skills. The `review-guides/` directory contains `main.jsonnet` and the instruction text in `review.md`. One instance publishes one ConfigMap:

```jsonnet
local review = importstr 'review.md';
function(project)
  [{
    apiVersion: 'v1', kind: 'ConfigMap',
    metadata: {
      name: project + '-review', namespace: 'support',
      annotations: { 'egregon.ai/skill': 'true' },
    },
    data: { 'review-ticket': review },
  }]
```

`project` is an agreed short name unique to the instance within `support`. Here is a registration with a single string argument that does not let callers execute arbitrary Jsonnet:

```yaml
apiVersion: egregon.ai/v1alpha1
kind: Template
metadata: {namespace: support, name: review-guide}
spec:
  source:
    repoURL: '<configuration Git URL>'
    targetRevision: '<reviewed revision>'
    path: review-guides
    directory: {include: main.jsonnet}
  parameters_schema:
    type: object
    additionalProperties: false
    required: [directory]
    properties:
      directory:
        type: object
        additionalProperties: false
        required: [jsonnet]
        properties:
          jsonnet:
            type: object
            additionalProperties: false
            required: [tlas]
            properties:
              tlas:
                type: array
                minItems: 1
                maxItems: 1
                items:
                  type: object
                  additionalProperties: false
                  required: [name, value, code]
                  properties:
                    name: {const: project}
                    value: {type: string, pattern: '^[a-z][a-z0-9]{0,30}$'}
                    code: {const: false}
```

This is the expanded contract. If the project already has a constructor for a closed schema of string TLAs, use it. For `project=orders`, expect `support/orders-review/review-ticket`. See `solution-installation` for the invocation. Creating the ConfigMap does not grant other agents `get` on it.

## Before publication

If a template creates an agent with access to Secret contents, obtain an explicit, unambiguous human instruction and separate confirmation under `secrets` before launching or publishing an automatically synchronized change. For ordinary connections, reference the input Secret filled in by a person. Keep placeholders out of continuously synchronized resources.

1. Check the main source, imports, Secret references and repository write permissions. When a Run has privileged outputs, trust in the source authors matters. Don't let callers substitute a source, appoint an arbitrary administrator or select someone else's connection through an unrestricted parameter.
2. Render with actual non-secret inputs. For the sample directory, use `jsonnet --tla-str project=orders main.jsonnet`. If the installation depends on native functions, also check the platform renderer's output. Review kinds, namespaces, names, references, labels, RBAC, dependency order and data retention. Consider a second instance: would names or selectors overlap?
3. Compare with the previous resource set. What will be deleted or replaced? Will human edits survive? A new parameter schema also applies to existing Runs. Prepare a compatible transition before changing the shared version.
4. Leave a clear source for the customer: what to edit, where to update dependencies, which resources must exist before installation and how to revert. If only preparation was requested, stop with the verified source.

References: `guides/templates/configuration-management`, `reference/common/template-source`, `reference/resources/template`, `reference/resources/cluster-template`, `reference/common/template-run-controls`.
