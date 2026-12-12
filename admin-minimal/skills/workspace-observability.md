# Diagnostics and Views

First understand the question. “Why wasn't this ticket processed?” requires facts about specific work. “What's stopping us from closing tickets by Friday?” needs a meaningful overview. “Which models consume the most?” needs comparable units and a time period. Don't build a permanent panel for a one-off question if a query suffices.

## Finding the cause of a failure

Start with a specific ticket, Run or agent. Record the time interval, namespace, UID and command or trace ID if available. Check current resource and dependency status. Use the narrowest sufficient telemetry scope. You need both function permissions and `query` on `Telemetry/default` in a namespace or `ClusterTelemetry/default` for the organization.

```sh
egregon help clustermcp/telemetry/get_schema
egregon clustermcp/telemetry/get_schema --args '{"namespace":"support"}'
egregon help clustermcp/telemetry/query_sql
```

Omitting `namespace` switches to organization-wide scope, including any retained history of deleted namespaces. A query for a specific namespace uses its current UID. Don't automatically widen the scope when data is unavailable.

Use the database, field and range view names from the returned schema. For example, if `otel_logs_range` and `EventName` are available, group observations from the last 15 minutes. Substitute the name from `database` and send the SQL through `query_sql` with the same scope:

```sql
SELECT EventName, count() AS observations
FROM <database>.otel_logs_range(
  start_ns = toUnixTimestamp64Nano(now64(9, 'UTC') - INTERVAL 15 MINUTE),
  end_ns = toUnixTimestamp64Nano(now64(9, 'UTC'))
)
GROUP BY EventName ORDER BY observations DESC LIMIT 20
```

Pass the boundaries to the range view itself: inclusive start, exclusive end, UTC nanoseconds. For a specific task, narrow the query and link stages using available identifiers. Sending, delivery and a reply are not three completed tasks. Distinguish a logical call, a retry and time spent waiting. Don't include request bodies or personal data in a report unnecessarily.

Delivery delay, filters, retention limits and lost observations can all produce an empty result. Don't call it zero usage or proof that no error occurred. For costs, specify the pricing source, unit and period. Separate estimated consumption from the amount actually charged.

## Making a View useful

Ask what decision the reader needs to make. A support manager might ask “Who's waiting for a reply and why?” Useful elements include unanswered requests, time waiting on customers, pending approvals, the responsible person and the age of the latest information. Choose a source, period and refresh mechanism for each conclusion. Don't infer progress from the number of running agents.

Check existing `View` and `ClusterView` resources. Choose scope according to inputs and audience. Read the View definition schema and allowed sources. For a new View, place the program and declaration in the parent template's Git source. Set `spec.programPath` to the relative program path, such as `views/support.jsonnet`. A `View` uses namespaced inputs in its own namespace. For multiple departments, use a `ClusterView` with explicit input scopes and a `ClusterTemplateRun`. Applying a declaration alone outside the installed source is not enough.

After synchronization check `status.render.state`, `lastSuccessTime` and errors. To inspect the published result, locate the actual MCP through `status.mcp` and read the help for `get_render`. Check data age and provenance, reader access and whether the conclusion is meaningful. Don't present a stale picture as current. For persistent buttons and chat input, use `a2ui`. Agree separately on collection volume, visibility and retention when configuring telemetry.

References: `guides/observability/telemetry`, `guides/observability/views`, `reference/tools/telemetry`, `reference/tools/views`, `reference/resources/view`.
