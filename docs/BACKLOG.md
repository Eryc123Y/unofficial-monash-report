# Backlog

Remaining items that require either a breaking public API change, an explicit
design decision, or a release-time action. Resolved 0.2.0 and 0.2.1 items are
listed in `CHANGELOG.md`.

## Deferred breaking API changes

- Public grey aliases: `monash-grey-dark` and `monash-grey-soft` are now
  defined as aliases of `monash-grey` (`#5A5A5A`) and `monash-grey-light`
  (`#E6E6E6`), and internal code uses only the three canonical names
  (`monash-grey`, `monash-grey-mid`, `monash-grey-light`). Removing
  `monash-grey-dark` and `monash-grey-soft` from `lib.typ` is a breaking public
  API change deferred to a future release (e.g. 0.3.0 or 1.0.0).

## Open design trade-offs

- Report chapters do not start on a new page by default (`docs/spec/SPEC.md`
  section 4.6). Changing this default would alter pagination of existing
  documents and the design mock; adding an opt-in option (such as
  `chapter-break: false`) is a design trade-off left for a future decision.

## Release checklist

- README preview images link to the `v0.2.1` tag, which must exist (with the
  refreshed `docs/preview/*.png`) before the README is published.
