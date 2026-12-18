# Virtual Veeam File Server release promotion

The [Prepare release PR workflow](../.github/workflows/release-promotion.yml)
runs daily at 07:17 UTC or from **Actions → Prepare release PR → Run workflow**.
For a manual run, leave **Show the release decision without editing GitHub**
selected to preview the batch. Clear it to let the workflow create or update a
draft. Both modes apply the same rules.

The workflow starts a draft from `develop` into `main` when at least one merged
PR is waiting and any of these conditions is met:

- At least 8 merged PRs are waiting.
- The oldest waiting PR was merged at least 30 days ago.
- At least 14 days have passed since the latest PR merge into `develop`.

An existing open `develop` → `main` PR is the release PR for that batch. The
workflow keeps the generated list in a single comment on drafts it created.
Use the PR description for your release checklist and notes. Since the PR uses
`develop` as its source, later merges appear in the PR diff immediately. Use
that diff when reviewing the release. Closing a draft while a threshold is
still met allows the next active run to open a fresh one.

## After the draft opens

1. Confirm the release version with the owner. VVFS uses Git tags as its version
   source; any suggested Release Drafter version should be reconciled with the
   approved version. Its first version is chosen by the owner.
2. Review the promotion diff against `origin/main`, the release target. Confirm
   the PR is mergeable and its required CI checks pass on the current revisions.
   Use the draft CodeRabbit review checkbox when available. Otherwise, once
   those checks pass and the owner approves marking ready, mark the release PR
   ready to trigger the review or request it on demand if needed. Complete the
   applicable review against the release base and resolve findings before merging.
   Recheck CI, mergeability and review coverage on the exact final base and head,
   including after any subsequent merge into `develop`. If a release-safety
   blocker needs a source fix, use a normal work branch PR and its
   [review gate](workflow.md#review-gate) against `origin/develop`, then recheck
   the updated promotion. Marking ready always requires owner approval.
3. With owner authorization, merge the release PR into `main` using a merge
   commit so the promoted `develop` commits remain in its history. Release
   Drafter prepares the draft release notes. Follow the
   [existing release process](workflow.md#release-process) to tag the exact
   release merge commit with the approved `vX.Y.Z` version. Confirm the
   tag-triggered Docker publishing workflow succeeds for AMD64 and ARM64
   and verify the version, SHA and applicable `latest` image tags. Review and
   publish the draft release notes with owner authorization. Real VBR validation
   and persistent deployment require separate authorization.

## One-time setup

Obtain standing owner authorization for automated draft creation and recreation
under the thresholds before enabling active runs. This authorization covers the
release drafts. Marking ready and merging still require their own owner approval.

1. In [Virtual Veeam File Server's environment settings](https://github.com/Migz93/virtual-veeam-file-server/settings/environments),
   create the `release-promotion` environment. Select **Selected branches and
   tags** and add a deployment rule allowing only the `develop` branch.
2. Create a fine-grained personal access token scoped to Virtual Veeam File Server with
   **Pull requests: write** permission. Save it as the `RELEASE_PROMOTION_TOKEN`
   secret in that environment.
3. Merge the workflow into `develop`, Virtual Veeam File Server's default branch. The preview job
   uses the read-only workflow token and has no promotion environment or
   promotion secret. Active runs use the environment secret to create drafts
   and refresh their summary comments.

If you rotate the token with a draft open, use a token from the account that
opened the draft.

For an early release, open an authorized draft from `develop` into `main` or
reuse any open promotion draft.
