# Section instructions

Per-section requirements. Each section lists what to write, its required
subsections, and which research brief sections to read for it.

The "Research brief sections" lines name sections of the brief written by
`research-integration`. They apply when a brief is available. When there
is none, the matching section of the existing README is the vendor
knowledge source. Anything the brief lists under "8. Open Questions and
Gaps" is unconfirmed: do not state it as fact.

The section structure comes from `package-docs-readme.md.tmpl`. Generate
the seven `##` sections in the order below. Do not add, rename, or reorder
`##` sections.

## Contents

1. [Overview](#1-overview)
2. [What data does this integration collect?](#2-what-data-does-this-integration-collect)
3. [What do I need to use this integration?](#3-what-do-i-need-to-use-this-integration)
4. [How do I deploy this integration?](#4-how-do-i-deploy-this-integration)
5. [Troubleshooting](#5-troubleshooting)
6. [Performance and scaling](#6-performance-and-scaling)
7. [Reference](#7-reference)

## 1. Overview

Research brief sections: 1.1 What is it?, 1.3 Data generated, 2.1
Recommended method, 3.1 Connection and authentication (for the API or
product version).

- Write one or two sentences only, summarizing what data the integration
  collects. Use the form: "The {Title} integration for Elastic enables
  collection of ...".
- Do not put use cases, bullet lists, or feature descriptions in the
  overview paragraph. Use cases belong only in `### Supported use cases`.

Required subsections:

- `### Compatibility`
  - List the compatible versions of the third-party software or hardware.
  - Include the tested Elastic Stack version compatibility. Use "or later",
    not "or higher" or "or newer".
- `### How it works`
  - Explain the collection method (syslog, API, log files, and so on).
  - Describe the data flow from the source to Elastic.

## 2. What data does this integration collect?

Research brief sections: 1.3 Data generated, 4.2 Event types, 7.2 Data
streams. Describe only the data streams the package ships, which can
differ from the ones the brief recommends.

- List the specific data types collected (logs, metrics, traces) as
  bullets with brief descriptions.
- Start the list with an introductory sentence ending with a colon.
- Use monospace for data stream names.

Required subsection:

- `### Supported use cases`
  - List three to five key use cases the integration enables.
  - Focus on value to the user (threat detection, compliance, monitoring).
  - Be specific: "Real-time threat detection", not "security".

## 3. What do I need to use this integration?

Research brief sections: 2.3 Vendor-side setup required, 3.1 Connection
and authentication (credentials, scopes, permissions), 6.3 Deployment
notes.

- List all prerequisites needed before installation.
- Group them under `###` headings by category. Example structure:

  ```markdown
  ### General prerequisites
  ### For audit log collection
  ### For metrics collection
  ```

- Include vendor-side requirements: admin access, API keys or
  credentials, network connectivity.
- Include Elastic-side requirements: Fleet and Elastic Agent,
  subscriptions.
- Exclude Elastic Stack version requirements. They belong in
  `### Compatibility`.

## 4. How do I deploy this integration?

Research brief sections: 2.3 Vendor-side setup required, 3.1 Connection
and authentication, 3.5 Reference documentation, 6.3 Deployment notes.
Take the Kibana configuration options from the package manifests, not
from the brief's "6. Configuration Plan".

Required subsections, in this order:

- `### Agent-based deployment`
  - Keep the standard Elastic Agent installation guidance and link from
    the template.
  - For network requirements use a `#### Network requirements` heading.
- `### Elastic Managed enabled integration`
  - Include only when the package manifest has
    `policy_templates[].deployment_modes.agentless.enabled: true`.
  - Use the block from the template comment verbatim. Place it directly
    after `### Agent-based deployment`.
  - Omit the subsection entirely when agentless is not enabled.
- `### Set up steps in {Product}`
  - Replace `{Product}` with the manifest `title`.
  - Vendor-side configuration only: what to do in the third-party system
    so it sends data to Elastic. Do not explain how to install the vendor
    product.
  - Use numbered steps with specific UI paths, for example "Navigate to
    **Settings** > **Logging**". Include CLI commands and example
    configuration where they apply.
  - For alternative methods use headings (`#### For syslog collection`),
    not bold text.
  - End with `#### Vendor resources`, listing the vendor setup links
    from the research brief's "3.5 Reference documentation" table or
    from the existing README. Omit this subsection if there are no
    vendor setup links.
- `### Set up steps in Kibana`
  - Elastic-side configuration: find the integration in Kibana, add it,
    configure it.
  - Describe each configuration option, taken from the `vars` in
    `manifest.yml` and `data_stream/*/manifest.yml`. Use the real variable
    titles and defaults.
  - When the package supports multiple input types, add one `####`
    subsection per input and tell the user to choose the setup
    instructions that match their configuration.
  - Input descriptions are plain text: "Audit logs (file)", not bold.
- `### Validation`
  - Steps to verify data is flowing, as a plain numbered list.
  - If needed, say how to trigger events in the vendor product.
  - Tell the user what to check in Discover. Use the actual dataset names
    in KQL filters, for example `data_stream.dataset : "cisco_asa.log"`.
    The dataset is the `dataset` value in `data_stream/<name>/manifest.yml`
    if set, otherwise `<package name>.<data stream name>`. Never assume a
    dataset name.
  - Mention the built-in dashboards if the package ships any under
    `kibana/dashboard/`.

## 5. Troubleshooting

Research brief sections: 3.1 Connection and authentication (rate limits,
token lifetime, required permissions), 4.6 Special parsing
considerations, 6.3 Deployment notes. The brief has no troubleshooting
section, so write only the issues these sections support.

- Every item must be specific to this integration.
- Start with this sentence:

  ```markdown
  For help with Elastic ingest tools, check [Common problems](https://www.elastic.co/docs/troubleshoot/ingest/fleet/common-problems).
  ```

- Use a `### Common configuration issues` subsection in problem-solution
  bullet format:

  ```markdown
  ### Common configuration issues

  The following issues are commonly encountered with this integration:
  - No data is being collected:
    - Verify network connectivity between the source and Elastic Agent host.
    - Confirm the listening port in the integration matches the destination port on the source device.
  - TCP framing issues:
    - When using TCP input with reliable syslog mode, ensure both sides use matching framing, for example `rfc6587`.
  ```

- Issue descriptions are plain text, not bold.
- Link to vendor troubleshooting documentation where it exists.

Exclude:

- Generic steps such as "Verify Elastic Agent health", "Check integration
  status", or "Capture agent diagnostics"
- Anything that applies to all integrations
- Tables with Symptom, Cause, Solution columns
- Separate per-input subsections; consolidate into
  `### Common configuration issues`

## 6. Performance and scaling

Research brief sections: 3.1 Connection and authentication (rate
limits), 3.3 Pagination, 3.4 Time-based filtering, 6.3 Deployment notes.

- Give scaling guidance specific to the inputs this integration uses and
  to sending this data to Elasticsearch. Do not describe the vendor
  product's own performance.
- Keep the standard sentence from the template:

  ```markdown
  For more information on architectures that can be used for scaling this integration, check the [Ingest Architectures](https://www.elastic.co/docs/manage-data/ingest/ingest-reference-architectures) documentation.
  ```

- If you add per-input guidance, use `###` headings, not bold text.
- Use monospace for configuration settings.

## 7. Reference

Research brief sections: 3.2 Endpoints / data paths, 3.5 Reference
documentation.

Required subsections:

- `### Inputs used`, kept verbatim:

  ```markdown
  ### Inputs used

  {{ inputDocs }}
  ```

- `### API usage`
  - Include only when the package uses an API-based input: `httpjson`,
    `cel`, `http_endpoint`, `aws-s3`, `gcs`, or `azure-blob`.
  - List the APIs used, with links to the vendor API documentation.
- `### Vendor documentation links`
  - Links that give useful general information about the product. Do not
    include links that are specific to troubleshooting.
- `### Data streams`
  - One `####` subsection per data stream directory under `data_stream/`,
    in this exact shape:

    ```markdown
    #### audit

    The `audit` data stream provides events from {source} of the following types: {types}.

    ##### audit fields

    {{ fields "audit" }}

    ##### audit sample event

    {{ event "audit" }}
    ```

  - Always include `{{ fields "<name>" }}` for every data stream.
  - Include the sample event heading and `{{ event "<name>" }}` only when
    `data_stream/<name>/sample_event.json` exists.
  - Use the real directory name of the data stream.

End the section with the two template functions from the template, each
on its own line:

```markdown
{{ ilm }}

{{ transform }}
```

They render as empty strings when the package defines no ILM policies or
transforms.

Group all data streams under the single `### Data streams` heading, as
the template does. Do not write one `###` heading per data stream.
