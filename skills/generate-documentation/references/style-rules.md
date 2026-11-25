# Style and formatting rules

Apply these rules to every section you write.

## Audience and tone

- Write for a technical audience: DevOps engineers, SREs, security analysts.
- Be specific. Instead of "configure the service", give the configuration
  snippet or the numbered steps. Link to official documentation for depth.
- Explain why a step is needed, not only what to do.
- Address the user directly as "you". Do not use first person (I, me, my).
- Use contractions: "you'll", "don't", "can't", "it's".
- Use active voice: "You configure..." not "The configuration is...".
- Be direct and friendly, not formal. Write like a minimalist: concise
  sentences, simple and precise words.
- Prefer periods to exclamation points. No exclamation points in body text.
- Do not use ellipses (`...`).

Wrong: "The user must configure the integration before data can be collected."
Right: "Before you can collect data, configure the integration settings."

## Lists

Every list must have an introductory sentence ending with a colon.

Wrong:

```markdown
- Item one
- Item two
```

Right:

```markdown
This integration supports the following:
- Item one
- Item two
```

- In lists, do not use bold for conceptual emphasis. List items are plain
  text. This includes setting names: write
  `- Listen Port (`tcp_port`): ...`, not `- **Listen Port** ...`.
- Never bold numbered step titles: write `1. Verify agent status`, not
  `1. **Verify agent status**`.
- Use `- ` for bullets, including nested bullets.

## Monospace

Use backticks for:

- Code and commands: `vault audit enable`
- File paths: `/var/log/vault/`
- Configuration values: `true`, `8200`
- Data stream names: `audit`, `log`

## Headings

- Use sentence case for all headings: `### Vendor-specific issues`, not
  `### Vendor-Specific Issues`. Only the first word is capitalized, plus
  proper nouns and acronyms (TCP, UDP, API).
- Do not rename template sections. Use the exact titles from the template.
- Never skip a level. `##` is followed by `###`, never directly by `####`.
- Never use bold pseudo-headers (`**Network requirements**`). Use a real
  heading at the right level.

Exact subsection names:

| Parent | Subsection | When |
|---|---|---|
| `### Set up steps in <Product>` | `#### Vendor resources` | Vendor setup links exist |
| `## Troubleshooting` | `### Common configuration issues` | Always |
| `## Reference` | `### Inputs used` | Always |
| `## Reference` | `### API usage` | API-based integrations only |
| `## Reference` | `### Vendor documentation links` | Always |
| `## Reference` | `### Data streams` | Always |

## UI elements

- Use bold only for UI elements the user navigates to or selects: menu
  paths, pages, buttons, and checkboxes. For example: "Navigate to
  **Settings** > **Logging**, then select **Apply**."
- Do not use backticks for UI elements. Backticks are for code, paths,
  values, and data stream names.
- Write UI labels exactly as the product shows them, even when a label
  contains a word this guide tells you to avoid. An input titled
  "Collect logs from Cisco ASA via TCP" in `manifest.yml` keeps "via".
  The word choice rules apply to your own prose, not to quoted labels.
- Take integration labels (input titles, setting titles) from the
  package manifests, not from the research brief or the existing README,
  which can differ from what the package defines.

## Links

These link styles break when the docs are published. Never use them:

- Anchor links: `[text](#section-name)`. To refer to another section,
  name it without linking: "see the Reference section below".
- `docs-content://` links. Use full URLs: `https://www.elastic.co/docs/...`.

When you include a URL from the research brief or the existing README,
copy it exactly. Do not modify, shorten, or rephrase URLs. Do not invent
URLs.

## Code blocks

- Always specify the language after the opening fence (`bash`, `yaml`,
  `json`, `text`).
- Never leave a code block empty.
- Never put a shell comment (a line starting with `#`) outside a code
  block. It renders as an H1 heading.

## Template functions

The README in `_dev/build/docs/` is a Go template that `elastic-package
build` renders. Write these functions literally; do not expand them:

- `{{ inputDocs }}` under `### Inputs used`.
- `{{ fields "<data_stream>" }}` for every data stream.
- `{{ event "<data_stream>" }}` only for data streams that have a
  `sample_event.json`.
- `{{ ilm }}` and `{{ transform }}` at the end of the Reference section.

## Word choice

Prefer concise phrasing:

| Avoid | Use |
|---|---|
| in order to | to |
| utilize, make use of | use |
| due to the fact that | because |
| at the present time, at this point in time | now |
| has the ability to, has the capacity to | can |
| in the event that | if |
| prior to, previous to | before |
| subsequent to | after |

Do not use: "just", "please", "and/or", "note that", "realtime" (use "real
time" or "real-time"), "thus", "very", "quite", "at this point", "a.k.a.",
"aka".

Replace Latin terms:

| Avoid | Use |
|---|---|
| e.g. | for example |
| i.e. | that is |
| via | using, through |
| vs | versus |
| ad hoc | if needed |
| vice versa | and the reverse |

Versions use "later" and "earlier":

| Avoid | Use |
|---|---|
| and higher, or higher, and newer, or newer | and later, or later |
| and lower, or lower, and older, or older | and earlier, or earlier |
| newer version, higher version | later version |
| older version, lower version | earlier version |

Other wording rules:

- State what something is rather than what it is not. Avoid "cannot X
  without Y"; write "you must Y before X".
- Use device-agnostic verbs: "select" (not "click" or "tap"), "select and
  hold" (not "long press"), "zoom out" (not "pinch").

## Missing information

Never invent facts, versions, steps, or URLs. If you cannot find the
information in the package, the research brief, or the existing README,
write this placeholder so a human can fill it in:

```markdown
<!-- INFORMATION NOT AVAILABLE - PLEASE UPDATE -->
```

## Self-review checklist

Before writing the file, reject and fix your draft if it contains any of
these:

- A list without an introductory sentence before it
- A Title Case heading
- An anchor link such as `[Reference](#reference)`
- A `docs-content://` link
- A first person pronoun (I, me, my)
- An exclamation point in body text
- An ellipsis (`...`)
- A version phrase using "newer", "older", "higher", or "lower"
- Bold used as a pseudo-header or on list items and numbered steps
  (bold on a UI element inside a step is fine)
- A UI label that does not match the manifest title
- A code block with no language
