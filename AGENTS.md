# responsive_data_grid

Binding contract for this repository.

Terms: [CONTEXT.md](CONTEXT.md). How the grid behaves and where its code
is: [doc/ontology.md](doc/ontology.md). Read the one you need, not both.

## How a PR is opened

Skill `rdg-open-pr`. Conventional Commits. Open ready, never draft. Then
run `rdg-pr-review-loop`.

## How a PR is reviewed

Skill `rdg-pr-review-loop` (+ `rdg-review-security` / `rdg-review-quality`).
Never assign `@copilot` as a reviewer. That assignment starts Copilot
code review. Do not use the bundled `/review` skill or
`request_copilot_review` for PRs in this repo.

The GitHub issue named by the PR is the spec. James Hancock is the court
on slop disputes.

## MUSTS

1. **Columns never stack** — every column stays on one line at every
   width. `GridLayoutMode.fixed` scrolls horizontally, like Kendo.
   `GridLayoutMode.responsive` scales the columns to exactly the width
   available, by the Bootstrap breakpoints. A layout change is tested in
   both modes, from phone to desktop width.
2. **Anti-slop** — no filler layers, no wrappers whose only caller is a
   one-line forward of the same signature, no speculative hooks.
3. **Anti-complexity** — smallest change that matches existing patterns.
4. **No hacks** — fix the cause. No swallowed errors, skipped tests,
   analyzer ignores or sleeps to get past a failure. If you cannot fix
   it, stop and say what you found.
5. **Findings are fixed, not parked** — every finding, nits and analyzer
   infos included, is fixed in the PR that found it. An issue records a
   finding; it does not defer one. Only James defers.
6. **Evidence first** — prove with `dart analyze` / `flutter test` in the
   package that changed (`responsive_data_grid/`, `client_filtering/`,
   `dotnet/`, `javascript/`).
7. **Dart naming** — types UpperCamelCase, members lowerCamelCase, files
   snake_case.
8. **Docs move with behavior** — a user-visible change updates the README,
   CHANGELOG and `doc/ontology.md` in the same PR.

## Speed and tokens

- **Small PRs, batched releases.** One concern per PR. Publish once for
  the PRs that are ready together. A bug that blocks an app ships alone.
- **Do it yourself** when it fits in one context. Delegate independent
  work that can run in parallel, and reviews.
- **Smallest model that can do the job**, with the effort set explicitly:

  | Work | First choice | Claude only |
  | --- | --- | --- |
  | Mechanical: runs, formatting, lookups | `gemini-helium`, low | Haiku, low |
  | Code and tests | `gemini-4-neon`, medium | Sonnet, medium |
  | Quality review | `gemini-4-neon`, medium | Sonnet, medium |
  | Security review | Opus, medium | Opus, medium |

  Go one step up only after a failed gate. The two reviews of a PR use
  different models. Haiku and Helium never review.
- **Tests:** run the test files you touched. CI runs the full suite.
- **Briefs:** give a child the goal, the limits and what done looks like,
  not your transcript.

## Merge and release

Merge without asking when both reviewers approve the head commit, no
finding is open and CI is green. Squash, then publish from `main`:

1. `flutter pub publish` from a clean worktree of `main`.
2. Publish `client_filtering` first when the grid needs a change in it.
   `pubspec_overrides.yaml` hides a missing release from CI.
3. Run the tests in a new app that gets the package from pub.dev.
4. Tell the apps that asked, with the version.
