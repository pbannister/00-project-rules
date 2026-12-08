# Skeleton Knowledge Graph

A map of the skeleton's directories, the files that relate them, and the products they generate.
It is a reference for a project owner who is deciding where a file belongs.

How to read it: start at `common.in/prompts/01-contract.md`, which names the authoritative file for each rule.
The other edges show the workflow, the prompt corpus, the history, and the products.

Legend:

- A solid arrow is a structural relation: one file invokes, references, or produces another.
- A dotted arrow is an informational relation: one file explains or ignores another.
- A subgraph groups files by role.
- `common.in/` is imported and not version-controlled; everything else is the project's own tree.

```mermaid
graph LR
  subgraph prompts
    direction TB
    C01[common.in/prompts/01-contract.md]
    C02[common.in/prompts/02-workflow.md]
    C03[common.in/prompts/03-conventions.md]
    COMMON[common.in/prompts/common/01-universal-rules.md]
    FLAVORS[common.in/prompts/flavors/]
    CAPABILITIES[common.in/prompts/capabilities/]
    SHARED_FEATURES[common.in/prompts/features/]
    HOWTO[common.in/prompts/how-to-write-*.md]
    LOCAL_PROMPTS[prompts/<br/>10-project.md, glossary, features, tasks, episodes]
  end

  %% Authority
  C01 -->|authoritative| C02
  C01 -->|authoritative| C03
  C01 -->|authoritative| COMMON

  subgraph history
    direction TB
    EPISODES[prompts/episodes/]
    TASKS[prompts/tasks/]
    RECORDS[records/]
  end

  subgraph narrative
    DOCS[documents/<br/>project-specific]
    SHARED_DOCS[common.in/documents/<br/>inherited]
  end

  subgraph tooling
    direction LR
    MAKE[Makefile]
    SCRIPTS[scripts/*.sh]
    TESTS[tests/*.sh]
    SHARED_TESTS[common.in/tests/*.sh]
    AIDER[.aider.*]
    CHILD[derived projects]
  end

  subgraph build
    MAKE -->|invokes| SCRIPTS
    MAKE -->|imports| SHARED_DOCS
  end

  subgraph products
    direction TB
    OUT[site.out/ & dataflow.out/ & logs/]
  end

  subgraph agents
    PROMPTS_DIR[prompts/] --> OUT
    SHARED_PROMPTS[common.in/prompts/] --> LOCAL_PROMPTS
  end

  %% Feature and task linkage
  TASKS -->|reference| SHARED_FEATURES
  EPISODES -->|reference| SHARED_FEATURES
  TASKS -->|load when needed| CAPABILITIES
  TASKS -->|load when needed| FLAVORS
  LOCAL_PROMPTS -->|extend| C01

  %% Workflow and scripts
  C02 -->|runs| SCRIPTS
  C02 -->|validates with| SHARED_TESTS

  %% Generated artefacts
  SCRIPTS -.->|produce| OUT
  C01 -.->|ignores| OUT

  %% Records and documents are templates for derived projects
  RECORDS -->|template for| CHILD
  DOCS -->|reference for| CHILD
  SHARED_DOCS -->|inherited by| CHILD

  %% Tool-specific config
  AIDER -.->|local tooling| CHILD
```
