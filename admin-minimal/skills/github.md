# Connecting GitHub to a project

Identify the owner and repository, what's in it and who needs which actions. “We have GitHub” is not an invitation to create an organization, change CI or transfer a repository.

## Distinguish three connections

| Caller | Purpose | Where to look |
|---|---|---|
| Template renderer | Read installation sources and dependencies | `Template` or `ClusterTemplate`: exact `repoURL`, revision and credential references |
| Project agent | Study the product and work with branches | Authorized Git client through a ProtocolAdapter or available MCP functions |
| Agent using the GitHub API | Read issues, PRs and CI status; perform agreed operations | Provided MCP or a separate authorized HTTP connection |

Being able to clone the product from a Sandbox doesn't mean the controller can read the template. Permission to write to a branch is not authorization to publish a release. When connecting multiple teams, separate access according to the actual permissions of the external accounts.

## First connection

Find an existing tool and check the permitted repository. If no connection exists, identify the minimum actions. Read access is enough to study the code. Tell the responsible person exactly which repository and access level to select using the company's approved authorization method. When using keys, provide only the public part for registration. Keep the private part in protected storage. Don't use the owner's personal keys in your working directory.

For SSH through an adapter, check both legs: the adapter verifies the trusted upstream, and the Git client verifies the adapter's public key obtained from a trusted source. Build the address from the actual Service and port, not a template name. For a verified SSH connection and a known-hosts path without spaces:

```sh
GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN_HOSTS" \
  git ls-remote --symref "$PROJECT_GIT_URL" HEAD
```

Substitute only verified local settings. Don't put a token in a URL. For HTTP use the permitted adapter interface and don't forward authorization across arbitrary redirects. Verify the repository ID and default branch. For a private repository, absence from a listing does not distinguish a wrong address from insufficient permissions.

## Handing the project to a team

Before the first write, study the README, contribution rules, branch protection, work in progress, build and effects of a push. Even a separate branch might trigger a release. Preserve other people's changes: use your own branch or a clean working directory and check the base before publication. Don't force an overwrite to resolve a conflict.

Give the team the exact repository, starting revision, approved access method, write boundaries and review rules. For CI questions, find the run for the specific SHA, attempt and relevant job result. A successful build does not prove deployment. If additional permissions are needed, return to the responsible person rather than looking for a more privileged connection.

References: `guides/integrations/protocol-adapters`, `reference/resources/template`, `reference/resources/cluster-template`. See also `protocol-adapter-authoring` and `solution-installation`.
