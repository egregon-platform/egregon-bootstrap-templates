# Automating work

Identify the trigger, what counts as a result, who receives it and what should happen if the previous job is still running. Don't call a reasoning model for every predictable step.

| Need | Mechanism |
|---|---|
| Periodically refresh data on a running panel | A local script and Sandbox schedule if interruptions while stopped are acceptable |
| Message an agent, enqueue a task or create a worker on a schedule | `Cron` or `ClusterCron` |
| Process independent tasks with limited concurrency | `Queue` or `ClusterQueue` and a worker template |
| Resume work in response to an agent event | `LifecycleSubscription` or `ClusterLifecycleSubscription` |
| Contact an existing colleague once | A targeted message, no permanent mechanism |

## Example: a daily summary

Once timing and source access are agreed, the following declaration works for an existing assistant in `support`:

```yaml
apiVersion: egregon.ai/v1alpha1
kind: Cron
metadata: {namespace: support, name: daily-summary}
spec:
  schedule: '0 9 * * 1-5'
  time_zone: Europe/Moscow
  action:
    message_agent:
      name: coordinator
      text: '@this Summarize open tickets by queue in this chat. Include the data retrieval time. Do not send replies to customers.'
```

An explicit mention invokes even a passive agent. Five fields and a time zone define the slot. Weekdays are not the same as business days on a holiday calendar. Missed slots are not automatically replayed. If no ticket can be missed, select unprocessed records based on source state rather than relying only on launch times.

## Example: one team per contract

For a large volume of contracts, submit each one as a separate task. Use a template with unique output names. Configure `template_ref`, `parameters`, `input_selector`, `max_workers` and `persistent_workers`. Check which agent gets the input. Reuse workers only when tasks can share history and data. Limiting worker Runs does not limit agents within a team or spending per contract.

Get the child MCP address from `status.mcp` and its help. For one assessment, send `expected_replies: 1`, the result's `response_schema` and a `payload` with a reference the worker can access to `enqueue`. For streaming, use `-1` and explicit `finish_replies`. With `0` there are no results, but completion is still required. Set up result delivery with `subscribe` and status checks with `get_task`. Permission to read queue results extends beyond one's own task. Keep different trust boundaries in separate queues.

A completion subscription reports an event, not approval of the result. Send the recipient the work identifier and what they should respond to. Avoid loops where each reply creates a new task. Before automating an external write, decide how to recognize a completed operation. When stopping work, distinguish blocking new launches, canceling a task and addressing the effects of actions already taken.

References: `guides/automation/queues-schedules-and-events`, `reference/tools/queues`, `reference/resources/cron`, `reference/resources/lifecycle-subscription`.
