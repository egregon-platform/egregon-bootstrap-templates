# Connecting to a company system over a standard protocol

Consider a ProtocolAdapter when an agent needs a standard `git`, `curl`, `ssh` or other client. If the only permitted action is “get an order by number,” prefer a dedicated MCP function rather than the whole protocol with a broadly privileged account. First look for an existing suitable connection.

## Choosing an implementation

Identify the trusted destination, protocol, port, external identity's permissions and credential refresh method. For a permanent connection use an existing template or add the adapter to the project template along with its network policy and consumer permissions. Reference the input Secret. See `solution-installation` and `template-authoring`.

The public `egregon-platform/egregon-bootstrap-templates` repository includes `envoy-bearer`, `envoy-aws-sigv4` and `sshpiper-fixed-upstream`. Availability in Git does not mean registration in this Workspace. Read the specific version and schema first.

- For HTTP, fix the upstream address in the proxy configuration and verify its TLS certificate and hostname. Don't let callers choose the host that receives the authorization header. For `envoy-bearer`, instruct the person to store the complete header value in the Secret, including `Bearer ` before the token. For streaming or WebSocket, check support and timeouts.
- For SSH, distinguish the adapter's service key from the upstream server's key. Both legs require trust. Everyone permitted to use an adapter with a fixed external account can exercise that account's permissions.
- For a custom configuration specify a trusted image, `replicas`, `ports`, resources, required inputs and readiness checks. Choose a Secret reload mechanism supported by the process. Don't build an open general-purpose proxy.

## Restrict adapter egress through network policy

**Explicitly set `spec.network_policy.external.mode: Restricted` on every ProtocolAdapter.** The `use` permission determines who can connect to the adapter. The adapter's own network policy determines where it can connect next. A network restriction only in the Sandbox, a fixed proxy destination and TLS verification do not replace that policy.

For example, if the adapter forwards an `Authorization` header to `https://api.example.org`, allow only that destination on TCP port 443:

```yaml
spec:
  network_policy:
    external:
      mode: Restricted
      rules:
        - fqdn: api.example.org
          ports:
            - {port: 443, protocol: TCP}
```

The existing `envoy-bearer` template builds the default rule from the same `upstream_host` and `upstream_port` as the proxy configuration. Follow the same principle in custom templates. Check the rendered result: the required port is the external service port `443`, not the adapter's incoming port `80` or container port `8080`.

Don't omit `mode`: the default `All` allows all external destinations not prohibited by the platform. A rule without `ports` allows all destination ports. If no external egress is needed, specify `Restricted` and `rules: []`. If a connection fails, identify the missing destination rather than switching to `All`.

## Create and grant access

For a one-time check or temporary connection you can create an adapter manually through the CLI. First inspect the current schemas:

```sh
egregon help clustermcp/protocol-adapter/create_protocol_adapter
egregon help clustermcp/protocol-adapter/patch_protocol_adapter
egregon help clustermcp/protocol-adapter/delete_protocol_adapter
```

For `create_protocol_adapter` supply `name`, the full `spec` and an explicit `namespace` for a ClusterAgent. The caller needs permission for the function, creation, `use` of input Secrets and `get` on ConfigMaps. `created_access_incomplete` means the object exists but the grant is incomplete. Do not repeat creation. For a template-owned adapter, edit its declaration.

Check `status.observed_generation`, conditions, actual replicas, `status.service.dns_name` and `status.service.ports`. Grant `use` only to intended consumers and verify connectivity from the right environment. In a shared Sandbox account for all members. On adapter replacement recheck the UID, address, port and keys. Don't disable server verification when a key changes.

If there's no connection, distinguish Sandbox access to the adapter from adapter egress to the upstream. If the connection works but the request is denied, identify the external identity used. Verify the required operation, not just an open port. Before disconnecting, find out who else depends on it and where external permissions must be revoked.

References: `guides/integrations/protocol-adapters`, `reference/resources/protocol-adapter`, `reference/tools/protocol-adapters`.
