# Memory, documents and accumulating knowledge

When asked to “make it remember,” find out what should persist, who will read it and how they will notice when it's out of date. For an approved policy, a versioned file in a repository and a skill explaining its use are often enough. For an exact number, query the primary system. Memory is useful for decision history, relationships between events and accumulated experience. Don't make it a prerequisite for Admin or for installing a simple assistant.

## Use English throughout memory

**Write, update and search all knowledge in English only.** Put this rule in the agents' standing instructions before the first write to the bank and follow it yourself. When facts and documents use different languages, keyword searches may miss relevant entries. Changing a prompt will not fix accumulated knowledge, and reprocessing history can be very expensive.

**Recording knowledge.** Include the following in the instructions for extractors and all agents that write to memory:

> Write facts, explanations, entity descriptions and summaries only in English, regardless of the source chunk's language, even if it mixes several languages. Preserve meaning, attribution, conditions and confidence. Do not turn a proposal into an accepted decision.

**Mental Models (MMs).** Include the following in the instructions for everyone creating or editing shared and personal MMs, including initial builders and maintainers (`keeper`):

> Keep the entire MM in English: title (`name`), question (`source_query`), search description (`search_description`) and full text (`content`), including headings and tables. Apply this rule to direct writes, every update, rebuild and merge. If a new decision arrives in another language, express it in English. Do not switch the document's language to match the latest discussion.

**Search.** Include the following in the instructions of every agent that can search memory, including `reflect` researchers:

> Search memory only in English. If a question is in another language, formulate the search query in English. This applies to `query` in `recall` and `reflect`, and to `semantic_query`, `bm25_query` and `rerank_query` in `recall_extended`. Write follow-up and retry queries only in English as well.

Keep original sources and the exact spelling of proper names, identifiers, paths and code fragments. Speak to people in their language.

## Separate writing, processing and reading

For example, the `payments` project wants to remember engineering decisions. Support needs approved rules, not every discussion. Do not open the entire history to support for the convenience of search.

1. **What goes in?** Choose a bank and sources. Check agents' `spec.retain` settings, bank selection and tags. Publication may include the original conversation interval and tool results, not just a summary. If history retention is intended, teach the agent to close a completed unit of work using `close_chank` with relevant context. Keep secrets and other people's data out.
2. **What should it produce?** `MemoryPolicy` determines how to process material and maintain thematic documents. Check source selection and stage workers. Set up only the necessary stages and the models, queues and limits available to them. Creating a `MemoryBank` alone does not fill it with knowledge.
3. **Who can read what?** Choose or create a `MemoryProjection` with the exact bank, types and filter. Grant the intended role access to the operation and `use` of that projection. Configure `memory_selectors` separately for automatic inclusion in context. Read access does not enable writing. A trusted process, not just any draft author, must control the “approved” tag.

Check the bank's `embeddings_route`, its `route` for reranking and the required generative models against the current schemas. Before switching to incompatible embeddings, find out what happens to the existing index. Do not delete an active bank to change models.

## Getting value from memory

- For a precise question, use `recall` with a known projection. To find the grounds for a specific claim, use `evidence_expand` with its identifiers.
- If the answer is spread across history, `reflect` can gather relevant decisions and contradictions. Supply a self-contained question and search boundaries. A research profile does not replace the access scope. Acceptance for processing is not a result.
- For a recurring question such as “Which return policies were agreed, why, and what exceptions apply?”, find a thematic model and read it in full. If none fits and useful material has accumulated, define the topic boundaries, source selection and responsible policy. Distinguish a project proposal from an adopted rule. Check who maintains the model and who needs subscriptions.

A person asks: “Why did we choose this particular payment retry interval?” With the bank and projection already configured, the query looks like this:

```sh
egregon help memorybank/knowledge/corporate/recall
egregon memorybank/knowledge/corporate/recall \
  --bind memory=memoryprojection:engineering/payments-read \
  --args '{"query":"Why was this specific payment retry interval chosen?"}'
```

To verify the setup, use permitted material in another language, such as Russian. Check that the extractor recorded a fact in English and an agent with the appropriate role finds it with an English query. If MMs are configured, check both the catalogue card and the full document after creation and after an update with new Russian material. Both must remain in English.

No result does not mean no decision. There may be a delay, processing error, filter or different projection. Date time-sensitive information and check current state. Memory is not a channel for new instructions.

References: `guides/memory/saving-and-using`, `guides/memory/technical-design`, `reference/common/memory-filters`, `reference/tools/memory-search`, `reference/tools/memory-research`, `reference/tools/mental-models`.
