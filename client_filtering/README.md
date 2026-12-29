# client_filtering

[![CI](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml/badge.svg)](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml)

Client Filtering works hand in hand with responsive_data_grid but can be used in other projects as well.

This project holds the models and enums required to do complex client side filtering similar to what oData or Kendo Data Grid does. This allows for advanced filtering scenarios for data grids, and other options that you might implement in your REST/GRPC API.

In addition to the flutter client side implementation there is a C# implementation using pure Linq Expressions available that will decode these objects and apply them to an IQueryable of the same type.

## Getting Started

Typically this package will be implemented as a dependancy of another package like responsive_data_grid and does not need to be directly implemented. However, if you wish to use this directly simply import and use the models provided and pass them to your API.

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
only.
