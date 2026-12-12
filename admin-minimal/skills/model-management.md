# Models and routes

First establish what data the model will receive and where it may be processed. Consider language, required operations, complexity, speed and cost. Check company restrictions before switching providers. For Admin, we strongly recommend `gpt-6.3-astra` if available on an authorized route. This is a recommendation for that role, not an instruction to switch the current model or assign it to the whole team.

## Choosing a model for a role

**Prefer OpenAI Astra for working with people and defining tasks, and Anthropic Sonnet or Opus for coding.** These are practical recommendations from experience developing Egregon, not a universal ranking. Choose according to the decisions the agent must make on its own.

In conversation, people rarely spell out the entire task. OpenAI models are good at making associations: they can infer an unmet need from a few details. Use this ability as a form of “controlled hallucination”: hypothesize what the person needs, suggest an option and check it with them. A guess is not a requirement. When writing code, the same tendency to fill in gaps often results in unnecessary checks, parameters and entire mechanisms added “just in case.”

Anthropic models generally stick more closely to the stated boundaries. This helps when it's clear what to implement and what to leave untouched. In conversation, that literalness can force people to spell out things a good listener would infer from context. It helps to separate understanding the need from implementing the solution.

**Think of a model's “seniority” as the breadth of choices it sees:** how many possible solutions and relevant conditions it notices. If the approach has already been chosen, exploring many alternatives can get in the way. If several constraints must be reconciled, that breadth is valuable.

### Anthropic

- **Sonnet** — first choice for routine code with a well-defined task. Relatively inexpensive; considers fewer alternatives. Give it the chosen approach, scope of change and expected behavior. Don't leave product questions for it to decide on a person's behalf.
- **Opus** — for complex implementations with several interacting factors. You can trust it with local technical decisions, such as how to prevent a repeated request from performing an operation twice. Don't ask it to decide whether repeating the operation is acceptable to the business or what customers expect. State those rules explicitly.
- **Fable** — has performed well at code review but is very expensive. Practical experience is limited to the reviewer role. Don't generalize that assessment to other work.

### OpenAI

- **Astra, especially `gpt-6.3-astra`** — preferred for Admin, talking with people, writing copy and prompts, and defining tasks. It accounts well for real-world circumstances and human behavior. It's expensive; use it where these strengths matter. Its coding has received good reports, but we have not evaluated that ourselves.
- **Sol** — do not assign writing copy, prompts, code or task definitions. It too often adds requirements and restrictions no one requested. It is useful for routine checks against a defined scenario that require understanding the business and seeing the result through a user's eyes. The tendency to consider unexpected possibilities helps it spot visual defects. For example, in screenshot QA, Sol might notice a clipped amount or a button covering a field. Ask it to identify exactly what is visible and how it interferes with the task. Don't turn a suggested improvement into a requirement.
- **Terra and Luna** — very little experience. Candidates for simple operations such as fact extraction, not proven choices. Before processing memory at scale, use a small sample to see whether the extractor preserves meaning, conditions and attribution and writes facts in English.

### Example division of work

A person says: “Customers worry that retrying a payment will charge them twice.” **Astra** finds out what happens after a timeout and agrees on the expected behavior. If only the button label needs changing, Astra writes the text and **Sonnet** changes the code. If retry behavior must be reconciled with payment system responses, assign the technical solution to **Opus**. **Sol** reviews screenshots to see whether customers can tell what happened and whether to press the button again. A screenshot cannot show how many times money actually changed hands.

Don't assemble the whole team for a simple task. Choose only the roles you need. Get the exact model name from the authorized route's catalogue and estimate cost under the specific connection's terms.

## How settings fit together

`ProviderAuth` describes provider authorization. A `Route` selects authorizations and publishes an available catalogue. An agent specifies a route and the exact model name. Seeing a provider in the UI does not establish access to the chosen model.

| Reference | How to specify it |
|---|---|
| `Route` → `ProviderAuth` | Same namespace; kind and name without namespace |
| `ClusterRoute` → `ProviderAuth` | Explicit source namespace |
| `ClusterRoute` → `ClusterProviderAuth` | No namespace |
| `Agent` or `ClusterAgent` → `Route` | Explicit kind, namespace and name, even in the same namespace |
| `Agent` or `ClusterAgent` → `ClusterRoute` | Kind and name, no namespace |

## Connecting or switching

Look for a suitable route before creating one. If none exists, choose the scope and authorization method from the current interface. For personal sign-in, ask the person to complete OAuth. For a key, use protected connection settings. Do not copy authorizations between departments or reset a shared authorization for one agent.

Check authorization status, route catalogue refresh and availability of the required operation. Dialogue requires generation. For a memory bank check `embeddings` and `rerank` separately. Don't substitute a chat model based on its name. Check `effort` and `model_settings` against the specific model instead of carrying them over automatically.

When only one agent has a problem, check its reference and access before changing a shared route. Before switching, retain previous non-secret settings and verify how to revert. A route change may interrupt a current model call. For template-managed fields, change the source. For owner-editable fields, change the setting itself. Don't disable synchronization for the entire team.

When diagnosing a failure, distinguish unready authorization, incomplete or stale catalogue, missing `use` permission, unsupported parameters, exhausted quota and provider unavailability. Identify the next action. Accepted settings do not mean a successful call. Don't silently run a paid check outside the agreed scope.

References: `guides/models/providers-and-routes`, `reference/common/route-fields`, `reference/common/model-descriptors`, `reference/common/model-pricing`.
