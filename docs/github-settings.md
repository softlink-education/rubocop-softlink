# GitHub settings runbook

Consumers install this gem from a git tag, so write access to this repository is arbitrary code
execution at lint time on every adopting machine and CI runner. These settings cannot be held in the
repository; an organisation admin applies them. Repository: `softlink-education/rubocop-softlink`,
default branch `main`.

## 1. Tag ruleset for `v*`

Blocks moving, deleting or force-updating a release tag. Creating a new tag is still allowed so
releases keep working. Only organisation admins can bypass.

Save as `tag-ruleset.json`:

```json
{
  "name": "Protected Release Tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": {
    "ref_name": { "include": ["refs/tags/v*"], "exclude": [] }
  },
  "rules": [
    { "type": "deletion" },
    { "type": "update" },
    { "type": "non_fast_forward" }
  ],
  "bypass_actors": [
    { "actor_id": 1, "actor_type": "OrganizationAdmin", "bypass_mode": "always" }
  ]
}
```

Apply:

```sh
gh api -X POST repos/softlink-education/rubocop-softlink/rulesets --input tag-ruleset.json
```

## 2. Require reviews on the branch ruleset

The existing "Protected Branches" ruleset has `required_approving_review_count` 0 and
`require_code_owner_review` false, so `.github/CODEOWNERS` never bites. Find its id, then read it:

```sh
gh api repos/softlink-education/rubocop-softlink/rulesets
gh api repos/softlink-education/rubocop-softlink/rulesets/<ID> > branch-ruleset.json
```

In the `pull_request` rule, set these parameters (leave every other rule and field as it is):

```json
{
  "type": "pull_request",
  "parameters": {
    "required_approving_review_count": 1,
    "require_code_owner_review": true,
    "dismiss_stale_reviews_on_push": true,
    "require_last_push_approval": false,
    "required_review_thread_resolution": false
  }
}
```

Then `PUT` the edited document back (the API replaces the whole ruleset, so send the full body, minus
the read-only fields `id`, `source`, `source_type`, `created_at`, `updated_at`, `_links`, `node_id`,
`current_user_can_bypass`):

```sh
gh api -X PUT repos/softlink-education/rubocop-softlink/rulesets/<ID> --input branch-ruleset.json
```

Check that the `@softlink-education/security` team has write access to the repository, or CODEOWNERS
review cannot be satisfied and PRs will block.

## 3. Verify

Ruleset state:

```sh
gh api repos/softlink-education/rubocop-softlink/rulesets \
  --jq '.[] | {id, name, target, enforcement}'
gh api repos/softlink-education/rubocop-softlink/rulesets/<ID> \
  --jq '.rules[] | select(.type=="pull_request") | .parameters
        | {required_approving_review_count, require_code_owner_review}'
```

Expect a `tag` ruleset covering `refs/tags/v*`, and the branch ruleset showing at least 1 and `true`.

Forced tag move is rejected (run as a non-admin, or an admin who has not bypassed). Use a throwaway
tag name that matches `v*`:

```sh
git tag v0.0.0-ruleset-check && git push origin v0.0.0-ruleset-check
git tag -f v0.0.0-ruleset-check HEAD~1
git push --force origin v0.0.0-ruleset-check     # expect: rejected by the ruleset
git push origin :refs/tags/v0.0.0-ruleset-check  # expect: rejected (deletion blocked)
```

The throwaway tag then cannot be deleted by a non-admin; an org admin deletes it with the same
`git push origin :refs/tags/...` command (bypass). Do not use a real release tag for this test.

## 4. Signing (optional, undecided)

Tags are protected, not signed. `v0.1.0` is unsigned. If the team decides to sign releases, re-cut with
`git tag -s` and add a `required_signatures` rule to the branch ruleset. Until then the README records
"protected, not signed".
