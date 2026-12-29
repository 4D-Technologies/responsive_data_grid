# Change Log

## [2.0.0] - December 29th, 2026

- **License changed** from Apache-2.0 to the source-available [Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md). Organizations with more than US$30 million in yearly revenue or financing need a commercial license. Earlier versions stay under Apache-2.0.
- The repository moved to [Objective-Holdings-Inc](https://github.com/Objective-Holdings-Inc/responsive_data_grid). No code changes.
- Fixed: the `client_filtering` constraint `^0.0.30` kept apps on an old `responsive_data_grid`. It now requires `client_filtering` ^0.1.0 and `responsive_data_grid` ^4.0.0.

## [1.0.0] - December 22nd, 2026

- `GridPrintButton`, `printGrid` and `buildGridPdf` print the current view of a `responsive_data_grid` (#54).
