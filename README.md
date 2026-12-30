# traffic

Use this package when you need to count what a site serves (visits, downloads, sales) per day without keeping anything about the caller.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/traffic", branch: "main")`
- `.product(name: "Traffic", package: "traffic")`
- `.product(name: "Traffic PostgreSQL", package: "traffic")`, which needs `traits: ["PostgreSQL"]` on the `.package` line

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Traffic` (library)
- `Traffic PostgreSQL` (library)

## Traits

- `PostgreSQL`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Traffic

- `Traffic` (enum)
- `Traffic.Caller` (struct)
- `Traffic.Channel` (struct)
- `Traffic.Event` (struct)
- `Traffic.Intake` (class)
- `Traffic.Kind` (enum)
- `Traffic.Ledger` (struct)
- `Traffic.Ledger.Entry` (struct)
- `Traffic.Ledger.Kind` (enum)
- `Traffic.Limit` (class)
- `Traffic.Pair` (struct)
- `Traffic.Pairs` (struct)
- `Traffic.Product` (struct)
- `Traffic.Provider` (protocol)
- `Traffic.Queue` (struct)
- `Traffic.Reconciliation` (struct)
- `Traffic.Source` (struct)
- `Traffic.Store` (protocol)
- `Traffic.Visitor` (struct)
- `Traffic.Zone` (struct)

### Traffic_PostgreSQL

- `Traffic.Database` (struct)
