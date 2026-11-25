---
name: generate-documentation
description: "Use when generating, rewriting, or modifying the README documentation of an Elastic integration package (_dev/build/docs/README.md). Builds package context, writes each template section, and validates the document structure with a static script. Self-contained: needs only the package files and the references bundled with the skill."
license: Apache-2.0
metadata:
  author: elastic
  version: "0.1"
---

# generate-documentation

Generate or modify the documentation of an Elastic integration package,
following the standard README template. The skill is self-contained: it
uses only the package files and the references and scripts bundled in
this directory. It needs no LLM provider configuration and no other
tooling to generate or validate the document.

## When to use

Use this skill when tasks include:
- writing the README for a new integration package
- regenerating an existing README so it follows the current template
- making a targeted change to an existing README ("add a troubleshooting
  entry for X", "update the compatible versions")
- checking that a README follows the template structure

## When not to use

Do not use this skill as the primary guide for:
- rendering `docs/README.md` from the template (`elastic-package build`,
  see `elastic-package-cli`)
- researching a vendor product from scratch (`research-integration`)
- reviewing package quality beyond documentation (`review-integration`)
- `changelog.yml` entries and version bumps (`package-spec`)

## Inputs

| Input | Default | Notes |
|---|---|---|
| Package root | Nearest parent directory with a `manifest.yml` | The directory that contains `manifest.yml` and `_dev/` |
| Mode | `rewrite` | `rewrite` regenerates the whole document. `modify` applies a targeted change. |
| Modification request | none | Required for `modify`. If the user describes a specific change, the mode is `modify`. |
| Doc file | `README.md` | A filename in `_dev/build/docs/`. Must end in `.md` and contain no path. |

If `_dev/build/docs/` has more than one `.md` file and the user did not
name one, use `README.md` and say which other files you skipped.

## Files

| File | Purpose |
|---|---|
| `references/package-docs-readme.md.tmpl` | The README template. Source of truth for section structure. |
| `references/section-instructions.md` | What each section must contain and which `service_info.md` sections feed it. |
| `references/style-rules.md` | Voice, formatting, word choice, and the self-review checklist. |
| `references/example-fortinet-fortigate.md` | A finished README. Use it for format and level of detail only. |
| `scripts/validate-readme-structure.sh` | Static structure validator. |

The output is always `<package root>/_dev/build/docs/<doc file>`. Never
write to `<package root>/docs/`; that directory holds build output and the
knowledge base.

## Workflow

### 1. Load the references

Read `references/package-docs-readme.md.tmpl`,
`references/section-instructions.md`, and `references/style-rules.md`
before writing anything. Read `references/example-fortinet-fortigate.md`
once to calibrate format and depth.

The example shows how to write, not what to write. Never copy its
content; none of it applies to another integration.

How to read the template:

- `{{/* ... */}}` blocks are instructions to you. Do not copy them into
  the output.
- `{[.Manifest.Title]}` means the `title` from the package `manifest.yml`.
- `{{ inputDocs }}`, `{{ fields "x" }}`, `{{ event "x" }}`, `{{ ilm }}`,
  and `{{ transform }}` are build-time functions. Keep them literally.
- Drop the `{{- generatedHeader }}` line. The document starts with the H1.
- Prose outside comments (for example the Agent-based deployment text) is
  standard wording. Keep it unless it does not apply to the package.

### 2. Build the package context

Read the package once, up front, and keep the facts for all sections.
Do not re-read files per section.

| Fact | Where |
|---|---|
| Name, title, description, version, type, categories | `manifest.yml` |
| Stack version constraint | `manifest.yml` → `conditions.kibana.version` |
| Inputs per policy template, with their `vars` | `manifest.yml` → `policy_templates[].inputs[]` |
| Agentless enabled | `manifest.yml` → `policy_templates[].deployment_modes.agentless.enabled` |
| Data stream names | Directory names under `data_stream/` |
| Data stream type, title, dataset, `vars` | `data_stream/<name>/manifest.yml` |
| Sample event present | `data_stream/<name>/sample_event.json` exists |
| What the data looks like | `data_stream/<name>/fields/*.yml`, and the sample event |
| Dashboards | `kibana/dashboard/` |
| Vendor knowledge | `docs/knowledge_base/service_info.md` |
| Existing documentation | `_dev/build/docs/<doc file>` |

`service_info.md` is the authoritative source for vendor-specific content:
compatibility, prerequisites, vendor setup steps, validation,
troubleshooting, and links. When it conflicts with anything else, prefer
it. For a doc file other than `README.md`, look in
`docs/knowledge_base/<doc file without extension>/service_info.md`.

If `service_info.md` does not exist, continue with the package files and
the existing README, and tell the user at the end that vendor-specific
sections may contain placeholders.

For a large `fields.yml`, do not read the whole file. The README lists
fields through `{{ fields }}`, so you only need the field groups to
describe what the data stream contains.

### 3a. Rewrite mode

Generate the document one `##` section at a time, in template order:

1. Overview
2. What data does this integration collect?
3. What do I need to use this integration?
4. How do I deploy this integration?
5. Troubleshooting
6. Performance and scaling
7. Reference

For each section:

1. Take the section and its subsections from the template.
2. Apply that section's requirements from
   `references/section-instructions.md`.
3. Pull the `service_info.md` sections listed for it. If none of them
   exist, read the whole file.
4. If the existing README has accurate content for the section, prefer to
   reuse it verbatim, unless it conflicts with the template, the
   instructions, or the style rules.
5. Write the complete section, including every subsection the template
   shows. Do not create `###` subsections the template and the section
   instructions do not call for, other than the prerequisite categories
   in section 3.

Rules that apply to every section:

- Never invent facts, versions, steps, or URLs. Where information is not
  available, write `<!-- INFORMATION NOT AVAILABLE - PLEASE UPDATE -->`.
- Follow `references/style-rules.md`.

### 3b. Modify mode

1. Read the existing document. If it does not exist, switch to rewrite
   mode and say so.
2. Decide the scope of the request:
   - **Specific**: the request clearly targets one to three sections, by
     name or by content ("update compatible versions" targets Overview).
   - **Global**: it affects the whole document: style changes throughout,
     applying the current template, adding or removing sections.
   - If the request is too vague to act on ("make it better"), ask the
     user what they want changed. If you cannot ask, treat it as global.
3. For a specific scope, rewrite only the affected `##` sections. Leave
   every other section byte-for-byte unchanged.
4. For a global scope, revise every section against the request.
5. In both cases, preserve content the request does not touch, keep each
   section header and level, and apply the style rules to the text you
   write.

Read package files and `service_info.md` only as far as the change needs.

### 4. Assemble and normalize

Apply these deterministic rules to the whole document. The validator in
step 5 checks them.

- **Title.** The first line is exactly
  `# <manifest title> Integration for Elastic`, followed by a blank line.
  There is exactly one H1.
- **Section order.** The seven `##` sections appear once each, in
  template order, separated by one blank line.
- **Fields.** Every data stream has `{{ fields "<name>" }}` in the
  Reference section.
- **Sample events.** `{{ event "<name>" }}` is present for a data stream
  if and only if it has a `sample_event.json`. Remove it otherwise,
  together with its `##### <name> sample event` heading.
- **Elastic Managed.** `### Elastic Managed enabled integration` is
  present if and only if agentless is enabled in the manifest. Use the
  block from the template verbatim, directly after
  `### Agent-based deployment`. Rename a legacy `### Agentless deployment`
  heading to the current one.
- **API usage.** `### API usage` is present only for API-based inputs.
- **Vendor resources.** Remove `#### Vendor resources` and any template
  placeholder links (`https://www.vendor.com/...`) if there are no real
  links.
- **Ending.** The file ends with a single newline.

In modify mode with a specific scope, apply these rules only to the
sections you changed, and report any violation you see elsewhere instead
of fixing it.

### 5. Write and validate

Write the document to `<package root>/_dev/build/docs/<doc file>`, then
run the validator:

```bash
bash <skill directory>/scripts/validate-readme-structure.sh <package root> [doc file]
```

The script prints one finding per line with a severity and exits with:

| Exit code | Meaning |
|---|---|
| `0` | No critical or major findings |
| `1` | At least one critical or major finding |
| `2` | Usage error, or the package or document was not found |

Fix every `CRITICAL` and `MAJOR` finding and run the script again. Fix
`MINOR` findings where the fix is unambiguous. Stop after three
validation rounds; if findings remain, report them rather than looping.

Do not edit the script or the template to make a finding go away.

### 6. Self-review

The script checks structure only. Read the final document once against
the self-review checklist at the end of `references/style-rules.md` and
fix what you find. Then confirm:

- Dataset names in the Validation subsection match the package.
- Every configuration option you describe exists in a manifest.
- Every URL came from `service_info.md`, the existing README, the
  template, or a package file.

If you changed the document during self-review, run the validator once
more.

### 7. Report

Tell the user:

- the file you wrote and the mode you used
- the final validator summary line, and any findings left open
- how many `INFORMATION NOT AVAILABLE` placeholders remain, and in which
  sections
- whether `service_info.md` was found
- that `elastic-package build` renders the template into `docs/README.md`

Do not run `elastic-package build`, and do not commit.
