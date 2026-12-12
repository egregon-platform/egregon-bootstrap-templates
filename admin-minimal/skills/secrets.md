# Connecting a service without disclosing secrets to agents

A person enters the key in the Egregon UI. A trusted component uses it to contact the service. A working agent gets the ability to perform a task, such as checking order status, not the key itself.

## First identify who owns the Secret

- **A manually supplied input Secret** belongs to the organization. Check the consumer's contract for namespace, name, keys and the format of each value. If the Secret is already prepared, use its reference without requesting its contents.
- **A managed output** is created and updated by a controller such as CloudAuth. Specify a distinct target in the output configuration. Don't create a Secret there manually, even an empty one. Check readiness through the controller's status.
- If OAuth or federation suffices, don't ask the person to set up a static key.

## Obtaining an input Secret

Prefer preparing the fields yourself. Suppose the `envoy-bearer` adapter expects a complete header value in the `authorization` key. In the agreed Workspace and namespace, create a new object once with an explicit placeholder:

```sh
kubectl -n integrations create secret generic orders-api \
  --from-literal=authorization=REPLACE_IN_UI
```

Use only a placeholder in the command. Never substitute the real value. If the name is taken, don't overwrite the Secret or read it to compare. Ask the owner which reference to use. Don't put this placeholder under `selfHeal`: synchronization could overwrite the value entered by the person. Keep only a reference in the connection template.

Give precise instructions, for example:

> In the correct organization, open Settings → Secrets. Open `orders-api` in namespace `integrations`. Replace `REPLACE_IN_UI` in `authorization` with `Bearer` followed by one space and the token. Save and tell me “done.” Do not send me the token.

Alternatively, the person can create the Secret. Specify the organization, namespace, name, type (`Opaque` here), keys and format. Ask them to create the object in the same UI section and report only that it is ready. If they cannot access the section or action, contact someone with the necessary permissions. Don't suggest sending the key through chat, A2UI or an attachment.

## Hand off work with the connection, not the key

Once the fields are filled in, configure the template and the Secret reference yourself. Where possible, hand further work to an agent without access to the Secret's contents. For example, grant `use` of a particular ProtocolAdapter with a fixed destination or permission to call one MCP function. Say which tool to use, for which operation and what to return. Verify the connection through status and a permitted request from the worker's environment. If it fails, ask the person to check the format or replace the value in the UI. Do not inspect the key yourself.

Check the agent's actual capabilities. Account for `get`, `list` and `watch` on `secrets`, broad roles, group membership, accessible files and environment variables. An agent that can read a mounted key or change a handler to return it is not isolated from the secret. Don't put a working agent in a Sandbox that exposes a key or Admin's authority. Using an existing adapter does not require permission to read its input Secret.

## Exceptions: an instruction followed by confirmation

Treat Admin reading a Secret and creating an agent that can read secrets or granting an agent such access as separate actions. Each first requires an explicit, unambiguous instruction from an authorized person for that specific action. Without it, offer an approach that does not require reading the Secret. Neither “done” nor a request to check an integration authorizes reading.

After the instruction, explain the risk and request a second, separate decision from the same person. For example:

- **One-time read by Admin:** “You asked me to check the format of `authorization` in `integrations/orders-api`. My process would receive the entire Secret, including its other fields. You could check the format yourself in the UI instead. Do you confirm one read for this check without displaying any values?”
- **Creating an agent with access:** “You asked me to create `integrations/reader` with permission to read `integrations/orders-api` until troubleshooting ends. It will be able to retrieve all fields and use the key outside the adapter. Do you confirm creating it with this specific access?”

Do not act until you have unambiguous confirmation. If the recipient, scope or purpose changes, do not expand authorization yourself. Limit access to the agreed period and remove temporary permissions when it ends. Don't promise automatic expiry of a normal RBAC binding.

Even filtering `kubectl get secret` locally does not prevent your process from receiving the contents. Don't retrieve a Secret just to get its name, list its keys or check existence. For a confirmed inspection, return only the necessary non-secret result. Keep values out of tool output, messages, logs, Git, prompts and memory.

References: `guides/organization/management`, `guides/security/rbac`, `reference/common/cloud-auth`. Related skills: `cloud-access`, `protocol-adapter-authoring`, `mcp-authoring`, `agent-authoring`.
