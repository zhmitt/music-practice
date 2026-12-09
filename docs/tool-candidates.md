# Tool candidates for future evaluation

This is the template's shared shortlist, not an implementation backlog or an
approved dependency list. Revisit an entry when its stated need actually arises;
no scheduled review, automatic installation or rollout. New sessions discover
this list through AGENTS.md and README.md.

Keep one compact entry per candidate: source, useful problem, evaluation trigger,
known limits and current decision. Update the entry after an actual evaluation;
link the owning change if implementation is later authorized. Do not copy the
list into per-session reports or turn candidates into workflow gates.

## OpenAI MCPFS

- **Source:** https://github.com/openai/mcpfs
- **Recorded:** 2026-12-05.
- **Decision:** saved for future evaluation; not installed, tested or adopted here.
- **What it offers:** exposes existing MCP tools, resources and skills through a
  filesystem interface. Tools become shell commands; resources become readable
  files. Multiple servers can share a discoverable namespace.
- **Potential value:** especially when many MCP servers/tools make discovery or
  client integration cumbersome, or when a shell-only agent needs existing MCP
  capabilities. Server count alone is not a reason to adopt it. The useful
  outcome would be less custom adapter code or easier selective discovery and
  result processing. Context/time savings remain unmeasured.
- **Evaluation trigger:** a concrete task is awkward with our existing native MCP
  clients or CLI, and MCPFS could remove that friction. A small first comparison
  would use one read-only documentation server on an existing suitable Linux
  environment, against the same task through native MCP or the existing CLI.
  Compare setup effort, discovery, output handling and failure behavior.
- **Known limits at review:** upstream calls it a developer demo, not production
  ready. Documented adapters target Linux FUSE / Linux guests over virtio-fs;
  do not assume macOS support. Interactive OAuth has no filesystem mapping.
  Resource/tool requests have a five-second timeout; failure does not establish
  that a remote effect did not happen. A read-only filesystem does not make
  callable tools read-only: server credentials and effect safeguards still apply.
- **Fit for our projects:** optional client-side adapter, not a replacement for
  MCP servers, project rules or release controls. Law Database already has a CLI,
  so demonstrate an advantage over that before adding another access path.
- **Before any later pilot:** recheck upstream maturity and these limitations;
  do not add a mandatory daemon, controller or fleet-wide dependency from this
  shortlist entry.
