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
6. **Evidence first** — in the package that changed
   (`responsive_data_grid/`, `client_filtering/`, `dotnet/`,
   `javascript/`), `dart analyze` the package and `flutter test` the test
   files you touched. CI runs the full suite before a merge.
7. **Dart naming** — types UpperCamelCase, members lowerCamelCase, files
   snake_case.
8. **Docs move with behavior** — a user-visible change updates the README,
   CHANGELOG and `doc/ontology.md` in the same PR. A docs-only PR is
   exempt.

## Speed and tokens

- **Small PRs, batched releases.** One concern per PR. Publish once for
  the PRs that are ready together. A bug that blocks an app ships alone.
- **Do it yourself** when it fits in one context. Delegate independent
  work that can run in parallel, and reviews.
- **Smallest model that can do the job**, with the effort set explicitly.
  Use the first choice when the host offers it, otherwise the Claude
  column:

  | Work | First choice | Claude |
  | --- | --- | --- |
  | Mechanical: runs, formatting, lookups | small Gemini tier, low | Haiku, low |
  | Code and tests | mid Gemini tier, medium | Sonnet, medium |
  | Quality review | Grok or Neon, medium | Sonnet, medium |
  | Security review | Sonnet, medium | Sonnet, high |

  Go one step up only after a failed gate, and never to Opus or above. The
  two reviews of a PR use different models; when only Claude is offered,
  they differ in effort. The small tiers never review.
- **Briefs:** give a child the goal, the limits and what done looks like,
  not your transcript.

## Merge and release

The orchestrator merges without asking when all of these hold:

- the ledger has `VERDICT: APPROVE` from both reviewers for the PR's
  current `headRefOid`;
- no ledger row is `open`, `still open` or `disagree`;
- `gh pr checks <n>` shows every check passed.

Squash-merge with the head SHA pinned. Never use `--admin` or bypass a
check. Then publish from `main`. When the grid needs a change in
`client_filtering`, release `client_filtering` first: the committed
`pubspec_overrides.yaml` hides a missing release from CI. For each
package:

1. In a throwaway clean worktree of `main`, which is never committed or
   pushed: if the package has a `pubspec_overrides.yaml`, `git rm` it
   (pub warns about a tracked file that is only deleted). Then run
   `flutter pub get`.
2. `flutter pub publish --dry-run`. Stop if a dependency does not resolve
   from pub.dev, `pubspec.yaml` has a path dependency, or the dry run
   warns.
3. `flutter pub publish`.

Then run the tests in a new app that gets the package from pub.dev, and
tell the apps that asked, with the version.

`ClientFiltering` goes to NuGet from GitHub Actions: in its project file raise
`<Version>` and rewrite `<PackageReleaseNotes>`, merge, then
`gh workflow run publish-nuget.yml`. James approves the run.
