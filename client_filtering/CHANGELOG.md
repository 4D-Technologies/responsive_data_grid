# Change Log

## [0.1.0] - December 29th, 2026

- **License changed** from Apache-2.0 to the source-available [Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md). Organizations with more than US$30 million in yearly revenue or financing need a commercial license. Earlier versions stay under Apache-2.0.
- The repository moved to [Objective-Holdings-Inc](https://github.com/Objective-Holdings-Inc/responsive_data_grid). No code changes.

## [0.0.31] - December 24th, 2026

- Fixed: average, maximum and minimum of a `DateTime`, `TimeOfDay` or `Duration` field threw. They now return a value of that type, and `Duration` also sums (#195).
- Fixed: the average of no values threw. It is now null.
- `intl` now has an upper bound, `<1.0.0` (#197).
- `formatResult` shows a `DateTime` as `yyyy-MM-dd HH:mm` (or in the `format` you pass), a `TimeOfDay` as `HH:mm` and a `Duration` as `h:mm:ss`.

## [0.0.30] - December 20th, 2026

- `Logic` adds `isNull`, `isNotNull`, `isEmpty`, and `isNotEmpty`, with matching `ClientFilteringLocalizedMessages`. Exhaustive `switch`es over `Logic` need the new cases.
- `Logic.endsWidth` is renamed `Logic.endsWith`. The old name stays as a deprecated alias.
- `AggregateResult.formatResult` takes an optional `format`.
- `filterItems` evaluates `Operators.or` instead of throwing, and `Logic.between` works on `DateTime` and `TimeOfDay`.
- `ListResponse` pages whole groups when `groupBy` is set, so `skip`, `take`, and `totalCount` count groups, not rows.
- `LoadCriteria` JSON includes `groupBy` and `aggregates`, and parsing accepts the .NET and JavaScript casing and enum names.

## [0.0.29] - September 3rd, 2026

- Use `material_ui` for `TimeOfDay` serialization instead of `package:flutter/material.dart`.
- Keep remaining APIs on shared Flutter types (`DateTime`, `foundation`).

## [0.0.28] - March 24th, 2025

- Update some versions

## [0.0.27] - January 27th, 2025

- Open up intl version constraint

## [0.0.26] - January 27th, 2025

- Enable oData query generation for filter, order, skip and take as extension methods

## [0.0.25] - November 29th, 2022

- Fix casing issue in serialization

## [0.0.24] - November 29th, 2022

- Fix serialization issue

## [0.0.23] - November 28th, 2022

- Add SimpleListResponse and ListResponse as wrappers that are returned from APIs supporting Client Filtering

## [0.0.22] - November 28th, 2022

- Improve Json serialization/deserialization
- Add result types

## [0.0.21] - November 28th, 2022

- Added the result types
- Updated to new dart enum types

## [0.0.20] - May 18th, 2022

## [0.0.19] - April 19th, 2022

- Updated to Dart 2.16
- Updated repro address

## [0.0.18] - September 10th, 2021

- Updated to Dart 2.14
- Updated linting and fixed various issues surfaced by the linter
- Fixed issue with json encoding of FilterCriteria

## [0.0.15] - September 8th, 2021

- Add Between Operator for numerics and date/times.
- Add Localization ability by setting the values in ClientFilteringLocalizedMessages.
- Use functions for copyWith so that nulls can be passed properly.
- Make FilterCriteria Strongly typed
- Make FilterCriteria hold list of values for filters on value lists where one to N values may be present.

## [0.0.7] - August 3rd, 2021

- Initial Release of the basic functionality to implement Client Filtering
