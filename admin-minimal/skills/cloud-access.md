# Access to AWS, Azure and Google Cloud

Use this skill to let an agent perform a specific cloud operation. Start with “the department's agent reads reports from this container,” not “connect the whole cloud.” Identify the owner, account or project, specific resources, operations and duration of access. Check existing integrations.

## Design the access path

`Cloud identity → CloudAuth → refreshed Secret → trusted ProtocolAdapter or McpController → cloud API`. The agent uses the tool or adapter. Don't grant access to the key or temporary session merely to perform the operation.

| Cloud | What to check for federation | Consumer |
|---|---|---|
| AWS, `AWSAuth` | Role, trust for the exact issuer, subject and audience in `status.federation`, permitted role actions and resources | For AWS APIs, a compatible signing adapter with the appropriate service and region. For EKS IAM or RDS IAM, the corresponding output and permissions in the target system |
| Azure, `AzureAuth` | Correct tenant and client, federated binding, resource role and token target | An adapter or MCP using the output specifically for that API |
| Google Cloud, `GCPAuth` | Project, Workload Identity Pool and Provider, trust constraints, service account if required, scopes and IAM | Consumer of a Google access token for the chosen service |

For shared connections, consider `ClusterAWSAuth`, `ClusterAzureAuth` or `ClusterGCPAuth` and explicit reference namespaces. Before establishing trust, verify `status.federation` for **this** installation and resource. Give the cloud administrator only public values and the precise permission required. Don't trust the entire organization for one project. If a static source has been agreed, prepare an **input** Secret with placeholders following the provider contract. For AWS, for example, use `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`. Ask the person to fill these in under Settings → Secrets or create the Secret themselves following your instructions. Reference it in `identity.secretRef`. Federation needs no such input Secret. See `secrets`.

## Connect and verify

In `spec.outputs`, set an output name, type and `secretRef` naming a distinct **output** Secret. For example, `AWSAuth` supplies a session through an output named `s3-session` of type `session` targeting `aws-reports-session`. CloudAuth itself creates and updates this Secret. Don't create a placeholder or ask a person to fill it in. An existing Secret owned by someone else causes `Conflict`.

External permissions come from the source identity. Multiple outputs of the same resource do not partition its privileges. Don't manually repair a controller-managed output. Check generation, `usable`, `refreshHealth`, status of the specific output and expiry. A current token may still work even when refresh is broken.

Connect the consumer to the output. For HTTP check the target API and TLS; for AWS check region and signing too. Verify the consumer actually picks up rotation. Grant the intended group only `use` of the adapter or the permitted MCP functions. Verify with a harmless read of the agreed resource. Distinguish obtaining a session, reaching the API and having permission for the operation. For example, permission to describe EKS in AWS does not imply permission to read Kubernetes objects.

For revocation, consider access to the consumer, cloud trust, existing sessions and other users of the connection. Don't delete a shared identity to terminate one user's access. Connecting a cloud account is not an assignment to deploy infrastructure.

References: `guides/integrations/cloud-auth` (examples for each cloud), `reference/common/cloud-auth`, `guides/integrations/kubernetes`, `guides/integrations/databases`.
