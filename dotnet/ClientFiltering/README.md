# Client Filtering

## Overview

This library uses a standard set of models and enumerations that can be passed on WebAPI endpoints and allow dynamic client side filtering, sorting, take and skip similar to oData without the cerimony, complex string functions, or the MASSIVE overhead of oData.

Combined with the Flutter responsive_data_grid or Kendo UI Grid control for example you can easily provide full featured server side filtering, sorting, and paging in a single line of code.

## Getting Started

### Add the nuget library

dotnet package add clientfiltering

### Create an HttpGet endpoint within an ApiController

```csharp
using ClientFiltering.Extensions;
using ClientFiltering.Models;

[HttpGet("SomeGet")]
public async Task<ActionResult<IEnumerable<SomeDto>>> List([FromServices] DbSession session, [FromBody] LoadCriteria? criteria = null, CancellationToken cancellationToken = default) {
    return Ok(await session.SomeCollection.ApplyLoadCriteria(criteria).ToArrayAsync(cancellationToken));
}
```

With a single line, we can apply our LoadCriteria to our collection which results in an IQueryable which you can then materialize or otherwise return whatever you wish.

### Flutter

Check out the responsive_data_grid control for a full implementation that "Just Works" (TM) and provides advanced functionality for a data grid.

### Kendo UI Grid and other grid style controls

Because of the structure of this library it is generally trivial to convert Kendo UI's grid or other similar products to generate HTTP requests for data that filter, sort and page using this library as it is styled after the basic functionality in Kendo UI Grid.

## TODOs

1. It would be nice if on .NET that this library was strongly typed when used as a client or allowed you to use Linq against the objects and would generate a LoadCriteria.
2. It would be nice to add direct T-SQL implementations or other language specific implementations outside of Entity Framework. This library has already been proven to work nicely with RavenDB as an example.

## Contributing

Pull requests most welcome to fix any bugs found or address any of the above TODOs or any additional functionality you'd like to see.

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
