# Changelog

## Unreleased

- `Softlink/StrongParametersInController` also flags `permit!`, `to_unsafe_h` and `to_unsafe_hash` on a params chain.
- `Softlink/WithoutTenantReason` also flags `ActsAsTenant.with_tenant(nil)` and `ActsAsTenant.current_tenant = nil`,
  and rejects a reason shorter than `MinReasonLength` (10) or starting with `TODO`, `FIXME`, `XXX`, `TBD`, `HACK` or `rubocop:`.
- `Softlink/BelongsToWithoutIndex` matches an expression index by whole identifier, not substring.
- Docs: `Softlink/BeforeActionSetter` notes that authorization must still run when converting to a reader.
- gemspec sets `allowed_push_host`; CI (rspec, rubocop, gitleaks) and CODEOWNERS added.

## 0.1.0

- First release: the shared `rubocop.yml` and eight custom cops (`Softlink/RestfulActions`,
  `Softlink/BeforeActionSetter`, `Softlink/ErrorsAddLiteral`, `Softlink/Strftime`,
  `Softlink/BelongsToWithoutIndex`, `Softlink/WithoutTenantReason`, `Softlink/StrongParametersInController`,
  `Softlink/ReaderChain`).
- `NewCops: enable`; wrapped arguments use a fixed two-space indent; `Layout/RedundantLineBreak` is off.
- Requires RuboCop 1.89 or newer.
