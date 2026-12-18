# Changelog

## Unreleased

- Dependencies are bounded to their current major (`rubocop ~> 1.89`, `rubocop-rails ~> 2.30`, `rubocop-performance ~> 1.24`, `rubocop-rspec ~> 3.5`, `lint_roller ~> 1.1`) instead of open-ended `>=`. Raising a bound is a gem release.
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
