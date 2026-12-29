# Responsive Data Grid for Flutter and Client Filtering

[![CI](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml/badge.svg)](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml)

This is a group of functionality that makes it easy to implement a data grid within flutter with full Kendo UI style functionality AND provide full client side filtering, order by, take, skip functionliaty that automatically translates to Linq expressions in .NET. (other languages can easily be added).

For more details go to the given project directories for more information.

[`responsive_data_grid_print`](responsive_data_grid_print) adds printing of the current view, as a separate package.

## Agent / example app setup (Windows, macOS, Linux)

The example app is instrumented with [`flutter_skill`](https://pub.dev/packages/flutter_skill) so an AI agent can screenshot, tap, type, and inspect the running grid. The MCP server is configured in the repo-root `.mcp.json`.

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and put it on your `PATH` so `dart` and `flutter` work in a terminal (`dart` is `dart.bat` on Windows).
2. From the repo root:

```bash
cd responsive_data_grid/example
flutter pub get
```

3. Restart Grok (or your MCP host) so it reloads `.mcp.json`. The `flutter-skill` server is started with:

```text
dart run flutter_skill:flutter_skill server
```

from `responsive_data_grid/example`. That uses the Dart SDK, not the npm `flutter-skill` native binary (which fails to spawn on some machines).

4. Run the example in **debug** (the binding is only registered in debug):

```bash
cd responsive_data_grid/example
flutter run -d macos      # macOS
flutter run -d windows    # Windows
flutter run -d linux      # Linux
```

If the MCP server reports that another instance is already running, delete the stale lock and retry:

- macOS / Linux: `rm ~/.flutter_skill.lock`
- Windows: `del %USERPROFILE%\.flutter_skill.lock`

## License

This software is **source-available** under the
[Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) (`LicenseRef-Objective-Holdings-SAL-1.0`). It is not open
source.

- **Free to use** as a dependency of your own product or service, for individuals and for organizations whose group
  (the organization plus every company it controls, is controlled by, or shares control with), in its last completed
  fiscal year, had gross revenue of US$30 million or less **and** raised US$30 million or less in equity or debt
  financing.
- **Commercial license required** if either figure is above US$30 million. You have 90 days after the end of the fiscal
  year in which you crossed it. Contact `licensing@git.objective.holdings`.
- **No forks, ports or competing libraries**, for anyone, except a temporary fork used only to send us a pull request.
- **Contributions welcome** under our [Contributor License Agreement](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CLA.md). See [CONTRIBUTING.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CONTRIBUTING.md).

This summary is not the license. [LICENSE.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) is the binding text.

Versions published before 2026-12-29 (up to commit
`0b9def16efaa8eac03c9495c75c875f730a53771`) were released under the Apache License 2.0 and remain under it, for those versions
only. The `javascript/` package was released under the ISC License until then.
