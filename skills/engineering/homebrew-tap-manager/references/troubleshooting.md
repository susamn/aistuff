# Troubleshooting

Read the failing step's log before matching a symptom here. `tap.sh release`
prints the last 30 lines automatically; otherwise:

```
gh run view <run-id> --repo susamn/<tool> --log-failed | tail -40
```

## `401 Bad credentials` on `repos/susamn/homebrew-tap`

```
homebrew cask: could not get default branch:
GET https://api.github.com/repos/susamn/homebrew-tap: 401 Bad credentials
```

`HOMEBREW_TAP_TOKEN` is unset, expired, or scoped to the wrong repo. **The
GitHub release still published** — only the tap push failed, which is why this
shows up as "brew installs the old version" rather than as a missing release.

Fix: mint a fine-grained PAT (owner `susamn`, only `susamn/homebrew-tap`,
Contents: read and write), then, in a terminal that is not this agent's:

```
gh secret set HOMEBREW_TAP_TOKEN --repo susamn/<tool>
```

Then re-run the failed job (`gh run rerun <run-id> --repo susamn/<tool>`) — no
need to cut a new tag, GoReleaser re-renders the cask from the existing release.
If the release was partially created, `--clean` plus a rerun is still safe.

`tap.sh doctor` reports this across every tool at once. The scaffolded workflow
fails fast on a missing secret *before* publishing, so new tools cannot hit the
half-released state; older workflows without that guard can.

## Token expired

Fine-grained PATs expire. Symptom is identical to the above. Re-mint and re-set
on every source repo. Personal accounts have no org-level secrets, so this is
per-repo — which is the main cost of the single-tap-many-repos shape.

## `tag already exists`

`tap.sh release` refuses before touching anything. If a tag was pushed but the
release failed in a way that needs the tag moved, do not force-push it — cut the
next patch version. Homebrew users who already installed the bad version get a
clean upgrade path; a moved tag gives them a checksum mismatch.

## `brew install` still gets the old version

In order:

1. `tap.sh status` — is the tap file actually bumped? If it shows `DRIFT`, the
   problem is upstream (see 401 above), not on the user's machine.
2. `brew update` — the tap is a git clone; it is only as fresh as its last fetch.
3. `brew uninstall <tool> && brew install susamn/tap/<tool>` — a tool that
   changed kind (formula → cask) does not upgrade in place.
4. Still tapped to a retired per-tool tap? `brew untap susamn/<tool>`.

## `SHA256 mismatch` on install

The release artifact changed after the cask was rendered — normally because a
tag was moved or a release re-uploaded. Cut a new patch version. Never edit the
checksum in the cask by hand; the next release overwrites it and the mismatch
comes back.

## `brew audit` fails on a generated cask

The fix is in `.goreleaser.yaml` (description wording, homepage, caveats), not
in the cask. Edit, commit, cut a patch release, re-audit.

## GoReleaser: `main` not found / no packages

`main:` in `.goreleaser.yaml` points at the wrong path. `.` for a root
`main.go`, `./cmd/<tool>` for a cmd layout. The scaffolder guesses from the
directory tree and is wrong whenever the binary name differs from the cmd
directory name.
