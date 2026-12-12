# ops-backoffice-saas

Backoffice: one Zammad per PRO municipality, where its staff work issues that
arrive from Triage through the portal Connector. Customisations live in
`zammad/` (migrations, seeds, `lib/ops/*` patches, `lib/tasks/ops/backoffice.rake`,
jobs) and `hacks/`.

## How it works docs

The flows between the portal, Triage and Backoffice are documented in
[`ops-portal/docs/how-it-works/`](https://github.com/slovensko-digital/ops-portal/tree/main/docs/how-it-works),
mostly `07-backoffice-connector.md`. When you change a flow here (triggers,
webhooks, core workflows, schedulers, subtasks, roles, article patches), open a
PR in `ops-portal` that updates it. Changes made in the Zammad admin UI count
too: they are not in this repo, so the docs are their only record.

## PR preview environments

A preview environment is made only for an `ops-portal` PR. It runs Triage and
the Backoffice Malacky from the branch with the same name in their repos (`main`
when there is none). To try a change from this repo in a preview, open the
`ops-portal` PR (the docs update, or an empty commit) from a branch with exactly
the same name as this one.

Locally, the portal's `bin/worktree` (see "Work on several branches at once" in the
[ops-portal README](https://github.com/slovensko-digital/ops-portal#work-on-several-branches-at-once)) follows the
same rule: an environment for a branch gets a worktree of this repo on the branch of the same name, `bin/worktree new
<branch> --backoffice` or `bin/worktree add backoffice` makes one.
