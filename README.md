# rubocop-softlink

One RuboCop configuration that every Softlink Education Rails project inherits, plus the custom `Softlink/*` cops.
The gem lints itself through the same `rubocop.yml` projects inherit.

## Adopting it in a project

1. Add the gem to the `Gemfile`, pinned to a release tag:

   ```ruby
   gem "rubocop-softlink", github: "softlink-education/rubocop-softlink", tag: "v0.1.0", require: false
   ```

2. Remove the project's own `rubocop*` Gemfile lines (`rubocop`, `rubocop-rails`, `rubocop-performance`,
   `rubocop-rspec`): this gem depends on all of them.

3. In `.rubocop.yml`, remove the project's own `plugins:` block and inherit instead:

   ```yaml
   inherit_gem:
     rubocop-softlink: rubocop.yml
   inherit_mode:
     merge:
       - Exclude
   ```

   `inherit_mode: merge: [Exclude]` makes a project's `Exclude` lists add to the shared ones instead of replacing them.

4. `bundle install`, then `bundle exec rubocop`. Anything the project still needs to differ on goes below the
   `inherit_gem` block as ordinary overrides.

`NewCops` is enabled: each RuboCop upgrade switches its new cops on, so expect an upgrade to surface a few offences.

## Requirements

RuboCop 1.89 or newer (`rubocop-rails` 2.30, `rubocop-performance` 1.24, `rubocop-rspec` 3.5 are the first versions
with plugin support), Ruby 3.3 or newer. The 1.89 floor is set by `Layout/ClassStructure`: from 1.89 it classifies
`private_class_method def` and wrapped class bodies, which the `private_class_methods` entry of the expected order
relies on. Older versions would accept that configuration and silently never fire.

### Dependency bounds

The five dependencies use pessimistic constraints (`rubocop ~> 1.89`, `rubocop-rails ~> 2.30`,
`rubocop-performance ~> 1.24`, `rubocop-rspec ~> 3.5`, `lint_roller ~> 1.1`): each floor above is also a ceiling at the
next major, so a new major release (breaking, or compromised) is never picked up by a consumer's `bundle update`;
adopting it takes a release of this gem. Minor and patch releases still flow through, as they must for `NewCops: enable`.
This gem's own `Gemfile.lock` is not committed, so its CI resolves the newest allowed versions on every run. Decision
(SSEC-231): bounds without a Dependabot/Renovate config, since neither can bump a gemspec constraint without a lockfile
and a major bump needs a human to review the new cops anyway. Revisit a bound when a new major of a dependency ships.

## House settings

`rubocop.yml` enables the four plugins and sets: line length 120; class and module length 100; method length 5
(a multi-line hash counts as one line); at most 4 parameters, keywords included; no inline `rubocop:disable`
comments; wrapped arguments indented a fixed two spaces (`Layout/ArgumentAlignment: with_fixed_indentation`); double
quotes everywhere; `Rails/I18nLocaleTexts`; `Style/ConditionalAssignment`
with `assign_inside_condition`; and a `Layout/ClassStructure` order (inclusion, constants, associations, validations,
scopes, callbacks, attribute macros, delegates, class methods, initializer, public, protected, private).

`Style/ConditionalAssignment` exists to stop `a = if x ... end` with a hanging `end`. Extract a method with guard
clauses, or use a one-line ternary (`a = flag ? x : y`, which is left alone).

### Wrapping is the author's call

Prefer a single line, but a long call may be wrapped where grouping related options reads better. No cop decides
that, so `Layout/RedundantLineBreak` stays off. What is enforced is the indent of a wrapped call:

```ruby
enum :suggestion_status, SUGGESTION_STATUSES.index_by(&:itself),
  validate: true, scopes: false,
  prefix: :suggestion
```

## The cops

All eight are enabled by default under the `Softlink/` namespace. None autocorrects.

| Cop | What it flags, and why |
| --- | --- |
| `Softlink/RestfulActions` | A public instance method in a controller other than `index show new create edit update destroy`. A custom action is a resource not yet named: extract a controller. Private and protected methods (a section, `private :name`, `private def`) and concerns are ignored. |
| `Softlink/BeforeActionSetter` | `before_action :foo` (also `prepend_`/`append_`) where `foo` is defined in the same class and only assigns an instance variable (`@x = ...` / `@x ||= ...`). Use a memoized private reader. Guards (calls, raise, render, redirect, head, authorize, several statements) are not flagged. **When converting, confirm authorization still runs on every action**: a setter that loads a scoped record (`current_user.orders.find(...)`, `policy_scope(...)`) is also an implicit access check, and a reader the action never calls drops it. Scoped lookups are deliberately not exempted, since that is the common shape of the setters this cop targets. |
| `Softlink/ErrorsAddLiteral` | `errors.add(attr, "string")`, an interpolated string, or `message: "literal"`. User-facing text belongs in the locale files; a Symbol, `I18n.t`, `t` or a variable is fine. |
| `Softlink/Strftime` | Any `.strftime` (and `&.strftime`). Use `I18n.l` for dates a person reads. A machine format (filename, wire format) belongs in the project's `Exclude` for this cop. |
| `Softlink/BelongsToWithoutIndex` | A `belongs_to` whose foreign key (`foreign_key:` honoured) has no index in `db/schema.rb` starting with that column. Polymorphic associations are checked as `[fk, type]`: an index leading with the fk counts, and so does one whose first two columns are the fk and the type in either order (what `t.references ..., polymorphic: true` generates). Silent when the table or column is not in the schema (STI subclasses, custom `table_name`, non-Active Record classes) or an expression index mentions the column as a whole identifier (a longer name that merely contains it does not count). |
| `Softlink/WithoutTenantReason` | `ActsAsTenant.without_tenant` (block or not), `ActsAsTenant.with_tenant(nil)` and `ActsAsTenant.current_tenant = nil` without a comment on the line directly above or at the end of the same line. The comment must be at least `MinReasonLength` (default 10) characters and must not start with `TODO`, `FIXME`, `XXX`, `TBD`, `HACK` or `rubocop:`; it checks that a reason exists, not that it is true. `unscoped` is out of scope (plain Active Record, not flagged). Runs only when the project's `Gemfile.lock` contains `acts_as_tenant`. |
| `Softlink/StrongParametersInController` | `params.permit`, `params.require`, `.permit` on a params chain, and `params.expect` with a hash or array argument. `params.permit!`, `to_unsafe_h` and `to_unsafe_hash` on a params chain are flagged as strong-parameter bypasses. `params.expect(:id)` is allowed. Writable attributes belong in the Pundit policy's `permitted_attributes`. Runs only when the project's `Gemfile.lock` contains `pundit`. |
| `Softlink/ReaderChain` | More than `Max` (default 2) bare readers off one object, such as `order.supplier.contact.email`: the caller reaches through objects it should not know (the Law of Demeter). Add a method or a `delegate` closer to the data. A reader is a call with a receiver, no arguments and no block, so query and Enumerable chains are not counted, nor are core Ruby, Rails, Pathname and money methods. Chains starting from a constant or `self` are not flagged. Specs are excluded. A project adds its own harmless hops (a client facade such as `corp.oliver`) to `AllowedMethods`. |

`BelongsToWithoutIndex` reads `db/schema.rb`. **Projects that use `db/structure.sql` get no checking**: the cop is silent
when there is no `schema.rb`.

The two gated cops use `requires_gem`, which reads the target project's `Gemfile.lock`, not this gem's.

### When `Gemfile.lock` is missing

`WithoutTenantReason` and `StrongParametersInController` only run when the target project's lockfile lists
`acts_as_tenant` or `pundit`. RuboCop skips a gated cop silently when it finds no `Gemfile.lock` (or `gems.locked`)
searching upwards from the config file, which would leave a project thinking it is protected when it is not
(an untracked lockfile, a gem-less CI checkout, a monorepo subdirectory).

Decision (SSEC-230): **warn, do not fail.** Each gated cop writes a warning to stderr, naming the cop and
the gem that gates it, when no lockfile is found. The cop is still skipped and the exit status is unchanged, so
results never change. A lockfile that exists but does not list the gem stays silent: that is a project that does not
use the gem. Failing the run (rejected) would break lint on checkouts that legitimately have no lockfile; staying
silent (rejected) is the gap this closes.

The warning comes from the cop, so it is once per RuboCop process, not once per run: under RuboCop's default
parallel mode each worker process warns once per cop, so it can repeat. It is also not shown when results come
from RuboCop's result cache (the cache key does not include lockfile presence), because cached files never invoke
the cop. Where the warning must show, such as CI, run with `--cache false` (add `--parallel`-off, `-P`, for a
single warning per cop). To silence the warning, run RuboCop from the project root with the
lockfile present, or disable the cop in `.rubocop.yml`.

## Development

```sh
bundle install
bundle exec rspec
bundle exec rubocop
```

The specs run real RuboCop through the gem's `rubocop.yml` for everything that is configuration rather than cop logic.
Specs that touch `db/schema.rb` reset `RuboCop::Rails::SchemaLoader`, which memoises at module level.

## Releasing

Releases are git tags; there is no gem push.

1. Update `CHANGELOG.md` and `lib/rubocop/softlink/version.rb`.
2. Merge to `main`, then `git tag v0.2.0 && git push origin v0.2.0`.
3. Projects move to the new release by changing `tag:` in their `Gemfile` and running `bundle update rubocop-softlink`.

### Release protections

Release tags (`v*`) are protected by a GitHub tag ruleset: they cannot be moved, force-updated or
deleted except by organisation admins. `main` requires a pull request with at least one approval and
a code-owner review (`.github/CODEOWNERS`). Tags are protected, not signed. The exact settings and
verification commands are in [docs/github-settings.md](docs/github-settings.md).

### Reserving the gem name on rubygems.org

Decision (SSEC-233): reserve `rubocop-softlink` on rubygems.org with an empty placeholder release, so a namesake
can never be registered by someone else. Status: **not yet reserved** (the API returned 404 on 2026-12-18); update
this line once a human has published the placeholder. Real releases stay git tags; nothing real is ever pushed there.

A human with a Softlink rubygems.org account (MFA required) does this once, outside this repo, so the in-repo
gemspec keeps `allowed_push_host` pointing at `https://rubygems.invalid` and can never push:

```sh
mkdir /tmp/rubocop-softlink-placeholder && cd /tmp/rubocop-softlink-placeholder
cat > rubocop-softlink.gemspec <<'GEMSPEC'
Gem::Specification.new do |spec|
  spec.name = "rubocop-softlink"
  spec.version = "0.0.0"
  spec.authors = ["Softlink Education"]
  spec.summary = "Reserved. Install from github.com/softlink-education/rubocop-softlink."
  spec.description = "Reserved, install from github: gem 'rubocop-softlink', github: 'softlink-education/rubocop-softlink'."
  spec.homepage = "https://github.com/softlink-education/rubocop-softlink"
  spec.license = "Nonstandard"
  spec.files = []
  spec.metadata["rubygems_mfa_required"] = "true"
end
GEMSPEC
gem build rubocop-softlink.gemspec
gem push rubocop-softlink-0.0.0.gem   # prompts for the MFA code
```

Afterwards, `curl -s -o /dev/null -w '%{http_code}' https://rubygems.org/api/v1/gems/rubocop-softlink.json` should
print `200`. Use a shared organisation account with MFA, not a personal one, and do not yank the placeholder.

### Consumers must pin the git source

A placeholder only helps if no project can resolve the name from rubygems.org in the first place.

- Always keep the `github:` source and a `tag:` on the gem line (see "Adopting it in a project"). A bare
  `gem "rubocop-softlink"` resolves from the first source that has it, which would be rubygems.org.
- Equivalent block form, which also scopes the source to this gem:

  ```ruby
  git "https://github.com/softlink-education/rubocop-softlink.git", tag: "v0.1.0" do
    gem "rubocop-softlink", require: false
  end
  ```

- Commit `Gemfile.lock`: it records the git remote and revision, so a changed source shows up in review.
- In CI run `bundle config set --local frozen true` (or `BUNDLE_FROZEN=true`) so a Gemfile that drifts from the
  lockfile fails instead of re-resolving.
- Keep exactly one global `source` line plus the pinned `github:` gem; do not add a second global `source`.
  Bundler 2.x refuses ambiguous multi-source resolution unless several global sources are declared.
