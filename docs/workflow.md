# Workflow

This project follows Miguel's Hubarr-style workflow where relevant.

## Development Tools

The project is Bash and Docker; there is no npm/Python application dependency
manifest. Runtime packages remain in the root `Dockerfile`. The separate
`.devcontainer/Dockerfile` provides Bash, ShellCheck, Git and Python for isolated
editing, linting and lifecycle tests on the same Ubuntu release as the runtime.
Python management code uses only the standard library.

Use Docker and the official Dev Container CLI on the development host. The
maintained host's ignored `LOCAL.md` records its short launcher commands. From
another checkout, the equivalent portable commands are:

```bash
python3 .devcontainer/manage.py up
python3 .devcontainer/manage.py exec bash -c 'shellcheck scripts/*.sh tests/*.sh'
python3 .devcontainer/manage.py exec python3 -m unittest discover -s tests -p 'test_*.py'
python3 .devcontainer/manage.py status
python3 .devcontainer/manage.py down
```

`exec` accepts a command and separate arguments; use `bash -c` explicitly for
wildcards or shell operators. Use the running container as `vscode` to edit
source and install development tools. Do not install project dependencies on
the host. Host Git and review authentication stay outside the tool container.

Launcher commands are intentionally serialized for each host user. An `exec`
command holds the lifecycle lock until it exits; other launcher commands,
including another `exec` or `status`, return a try-later message meanwhile.
Finish or close that command before using the launcher again. This also prevents
cleanup during a command whose process name happens to match an allowed idle name.

The tool container has one source bind and no separate Docker socket or host
authentication-directory mounts, published ports or persistent volumes. The source
bind includes readable ignored files; Git ignore rules do not exclude them from
the container. Keep passwords, tokens, SSH keys and other credentials outside the
checkout. Image-installed tools survive rebuilding; writable home,
caches and ad-hoc installed dependencies disappear when it is removed. Add
required tools to its Dockerfile. The manager rejects mismatched ownership/mounts
and defers cleanup when it detects active development processes. The process-name
check is best-effort and can miss processes that use an allowed idle name. Use the
launcher's `exec` command and check concurrent chats before cleanup.
One fixed development container name is supported per Docker host;
preserve another checkout's container rather than replacing it.

Runtime builds and the disposable integration suite run with Docker on the
host, as described in [TESTING.md](../TESTING.md). They do not require real VBR
credentials, a LAN IP or a persistent Compose deployment. Do not run the example
Compose deployment as a development startup command.

## Branches

- `develop` receives normal work through PRs.
- `main` is stable/released.
- Work branches use names like `feat/initial-docker-prototype`, `fix/auth-reconciliation`, `docs/readme-update`, or `ci/docker-tests`.

Do not push directly to `develop` or `main` unless the user explicitly asks.

## Pull Requests

Work-branch PRs target `develop`. Use semantic PR titles because they become release-note entries.

Suggested PR body:

```markdown
## Summary

One or two sentences on what changed and why.

## Changes

- Meaningful change
- Another meaningful change

## Test plan

- Commands run
- Anything not verified locally
```

## Image Publishing

See [release promotion](release-promotion.md) for automated draft PR setup,
review, and the stable release sequence.

Pushes to `develop` should publish:

```text
ghcr.io/migz93/virtual-veeam-file-server:develop
ghcr.io/migz93/virtual-veeam-file-server:sha-<shortsha>
```

Pushes to `main` prepare the next draft release using Release Drafter. Once
the owner approves the release version and the release PR has merged, push a
stable version tag `vX.Y.Z` on that exact merge commit on `main`. This starts
the stable Docker publish for AMD64 and ARM64:

```text
ghcr.io/migz93/virtual-veeam-file-server:vX.Y.Z
ghcr.io/migz93/virtual-veeam-file-server:latest
ghcr.io/migz93/virtual-veeam-file-server:sha-<shortsha>
```

The stable publish workflow can also be run manually from a stable version tag.
Stable publish runs are serialized. The workflow builds by digest and rechecks
the remote tag and main's first-parent history before assigning public image
tags. Only the highest stable version tagged on that history updates `latest`;
rebuilding an older tag republishes its version and SHA images. The
seven-character SHA tag format is retained for existing users.

## Release Process

1. Confirm the intended semantic version with the owner. VVFS uses Git tags
   as its release version source. No application version files need updating.
2. Open or reuse a draft PR from `develop` into `main`. Review the exact
   promotion diff against `origin/main`, check CI and complete the applicable
   release PR review. Obtain owner approval before marking ready and merging.
   Merge with a merge commit to preserve `develop` ancestry.
3. Reuse the Release Drafter draft, ensuring its tag and title match the agreed
   version. Push the approved `vX.Y.Z` tag on the resulting merge commit.
4. Verify the tag-triggered stable Docker publish and both architectures. Edit
   the draft notes with features, fixes, security and maintenance, upgrade or
   compatibility notes when relevant, Docker tags, and the included PR list.
   Include a comparison link to the previous release when one exists.
5. Publish the draft GitHub release with owner authorization. Real VBR testing
   and persistent deployment remain separate operations.

Release Drafter uses semantic PR titles and category labels to suggest a
version. A breaking-change marker or the `major` label selects a major bump,
features select a minor bump, and other changes select a patch bump. Includes
are filtered by the existing `skip-changelog` convention. Inspect any mismatch
between the suggested and owner-approved version before publishing.

The first draft uses the initial repository commit as its comparison baseline
until a stable release is published. Confirm the first version with the owner
and review the complete initial changelog before tagging or publication.

Base image and dependency update PRs should receive normal review and CI. Do not auto-merge them initially, because Veeam compatibility depends on Linux, systemd, and OpenSSH behavior.

## Dependency Updates

Dependabot checks both the runtime and development Dockerfiles, plus GitHub Actions, weekly and assigns new update PRs to `Migz93`. Existing schedules, limits and commit-message rules remain unchanged.

Both entries target `develop`, which is currently the repository's default branch. Their `assignees` lists therefore apply to version and security update PRs. GitHub ignores these assignees for security updates when an entry targets a non-default branch; if the default branch or update targets change, retain the version-update entries and configure assignees for the default branch too. See the [GitHub assignees reference](https://docs.github.com/en/code-security/reference/supply-chain-security/dependabot-options-reference#assignees).

## Review Gate

After the required checks pass and the intended work is committed, follow
the [maintainer's independent code review](../AGENTS.md#review-gate) against
`origin/develop`.
Follow workspace guidance for independent Codex review. The task budget is
ten calls for general in-scope findings and ten further calls for critical
issues or concrete merge blockers. Full, delta, and started failed or
incomplete attempts count. A new review chain does not reset the task count.
Fix applicable findings or record their disposition, rerun affected checks,
and commit any fixes before requesting a delta on the new head.
Verify fixes, dispositions, and regressions caused by the fixes in a delta.
Obtain fresh full clearance at the current scope and stop when it clears.
Clearance applies to the exact base and head. A moved base or rewritten
history requires fresh full review of the affected change within the budget.
For equivalent shared changes, review one representative implementation,
validate each repo, and review material local differences. Record exact
base/head and coverage per repo in private task records.

Offer the optional CodeRabbit CLI review after independent clearance and run
it only with owner authorization. Use the workspace CLI budget of up to four
authorized calls per changeset, with the third and fourth reserved for
unresolved findings or material fixes. Ask before a fifth. Report actual
coverage and any excluded scope. Take edits from either CodeRabbit stage
through validation and independent review within the same task budget.
After independent clearance and a clean CLI result or owner-approved skip or
acceptance, obtain any outstanding authorization and open the PR as a draft.
The owner can use CodeRabbit's review checkbox on the draft when available,
or mark the PR ready to trigger its configured review. Keep automatic draft
reviews and reruns on pushes off. Report the actual bot result on its reviewed
commit and consolidate actionable fixes through validation and independent
review within the same task budget. Keep owner approval for PR creation,
marking ready, merging and release.
Pushing requires the owner's request. Use semantic PR titles. Tooling and
documentation work does not trigger live deployment. Persistent runtime
setup and real VBR testing are separate operations.

## PR Title Validation

The Semantic PR check runs on `pull_request` events (opened, edited,
synchronize and reopened). It validates the title from the event payload without
checking out PR code, accessing secrets or requesting token permissions. Accepted
types are `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`,
`revert`, `style` and `test`; optional scopes and a breaking-change `!` are
supported. Keep the title accurate when reviewing and merging a PR.

The check runs the workflow from the PR merge ref, so a PR can change its own
formatting check. Review workflow edits and the final title before merging;
this check is a formatting aid, not a trusted approval boundary. Fork PRs may
wait for GitHub's normal contributor approval before checks run.
