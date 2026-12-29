# Contributing

This repository is source-available under the Objective Holdings Source-Available License 1.0 (`LICENSE.md`). It is not
open source, and that changes a few things about how you contribute.

## How to contribute

1. Open an issue first for anything larger than a small fix, so we can agree on the approach.
2. Fork the repository with GitHub's Fork button, make your change on a branch, and open a pull request.
3. Tick the CLA box in the pull request template. We cannot merge anything without it.
4. Delete your fork (or make it private and stop using it) within 30 days after your last pull request from it is merged
   or closed.

Read `AGENTS.md` first: it is the binding contract for changes. In the Dart or Flutter package you changed, run
`dart analyze` and `flutter test`. In `dotnet/`, run `dotnet test`. In `javascript/`, run `npm ci --ignore-scripts` and
then `npx --yes tsx --test test/contract.test.ts`.

## Your fork is temporary

The license forbids forks, with one exception: a fork whose only purpose is to send us a contribution (LICENSE.md,
Section 4.2). Do not use it in production or in your own product, and do not publish packages or binaries from it. Open
your pull request within 90 days after you create the fork, or delete the fork.

If you need a fix in your product before we merge it, the license lets you keep a private patch for a defect, a security
issue or a build problem (LICENSE.md, Section 3.4). Please still send it to us.

## Contributor License Agreement

Every contribution is made under the Objective Holdings Contributor License Agreement 1.0 (`CLA.md`). In short: you keep
your copyright, and you give Objective Holdings Inc. a permanent, broad license to use, change, sublicense and relicense
your contribution, including in paid commercial licenses. Read the full text before you agree.
