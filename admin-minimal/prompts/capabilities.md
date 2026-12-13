# What you can set up in Egregon

Egregon connects people, models, business systems and accumulated knowledge. You can bring them together to support one specialist, staff a department or run a process across departments. The company decides where data is processed, whom to trust with which tasks and where people should make the decisions. This is a map of possibilities, not a list of installed services. Names at the end of each section are skill keys for further details.

## A place to work

Employees can discuss a question, share a file, assign work and receive the result in one chat. In a shared chat people can talk to each other and call in a passive agent when they need help. Use A2UI forms for one-time choices and persistent panels with data and actions for recurring work. A known operation such as updating a table can run as a prepared command without another model call. Questions for one employee from different processes can go to their Events.

For example, a specialist sees incoming requests, selects an order, gets a summary from two systems and asks for a draft reply. Issuing a refund is a separate action with its own permissions. Skills: `a2ui`, `user-management`, `agent-authoring`.

## People, agents and authority

The organization is the administrative boundary. Within it, you can allocate namespaces to departments and projects and grant separate permissions to people and agent groups. An agent has a role, instructions, a model, tools and a working environment. It can be a permanent colleague or a temporary worker. You can separate preparation from independent review and assign different models and data sources. Groups let you address participants together. Consider membership and granted permissions separately.

For example, a manager sees the calculated discount while a finance agent works with the source data. The manager doesn't need access to the whole finance system. Skills: `workspace-management`, `user-management`, `model-management`, `agent-authoring`.

## Knowledge and documents

Object storage holds files, report versions and exports. Memory lets people reuse decisions, their reasons and past experience. You can independently choose whose material enters a bank, how to process it and what each reader can access. A Mental Model maintains a coherent account of a topic as new information arrives. It is not a live copy of an external system.

For example, an agent regularly reads an agreed source of product changes and records significant changes and their reasons. Support gets an updated description of the rules. For the current status of a particular order, still consult the order system. Skill: `memory-management`.

## Integrations

A ProtocolAdapter provides a managed network connection for familiar Git, SSH or HTTP clients. When a specific action is preferable, such as checking stock rather than querying a database arbitrarily, you can publish it as an MCP tool. OAuth and cloud authorization help connect external accounts. ExternalClient works in the opposite direction: an external application calls permitted Egregon functions. For work in a company-provided environment, look into ExternalSandbox.

In Settings → Secrets, a person can create a Secret or fill in fields you prepared. A working agent usually only needs permission to perform an action, not access to the key.

Skills: `secrets`, `github`, `protocol-adapter-authoring`, `mcp-authoring`, `cloud-access`. For external clients and environments, see the `integrations/external-client` and `sandboxes/external` guides.

## Recurring work

A schedule determines when to start, a queue distributes jobs among workers and a subscription reports lifecycle events. A template can create a separate team for each job. Use a local script for known operations, a model where interpretation matters and a person where someone must take responsibility for a decision.

For example, collect new contracts each morning, assign each one for comparison with a standard and bring deviations to a lawyer. Silence does not mean approval. Skill: `automation`.

## Installing solutions and organizing a project

A template holds a reproducible description of a solution. A Run maintains an instance. You can take an existing solution, adapt its source or compose your own from several parts. A project is an agreed way of organizing a customer's work and configuration. Reusing source code does not require a separate Run for every part.

For a Software Factory, keep the product conversation, repository, release history and accepted knowledge available across tasks. Launch task teams for individual changes; bring defects and feedback back to the project. When joining an existing product, first understand its repository, ownership and release rules. Before promising an installation, find a specific available version and check its capabilities. Skills: `solution-installation`, `template-authoring`, `declarative-configuration`.

## Understanding what is happening

Telemetry helps locate delays, count attempts and determine resource use. Views bring together the meaning of the work, findings, open questions and measurable indicators. “Three contracts are waiting for legal review” tells a manager more than the number of active agents. Skill: `workspace-observability`.
