# Cask or Formula?

Decide once per tool, at `add` time. Changing later means users reinstall.

```
        is there a compiled binary to ship?
                    │
         ┌── yes ───┴─── no ──┐
         ▼                    ▼
   Casks/<x>.rb         Formula/<x>.rb
   GoReleaser writes    you write, `bump` maintains
   it on every tag      (script, or build-from-source)
```

## Cask — the default for Go tools

`Casks/<x>.rb`, rendered by GoReleaser's `homebrew_casks:` block on each tag.

- Install is a tarball download and a symlink. No Go toolchain on the user's
  machine, no multi-minute compile.
- The file is **generated**. Hand-editing it is pointless — the next release
  overwrites it. Change `.goreleaser.yaml` and cut a patch release instead.
- Per-platform `url`/`sha256` come from the release artifacts, so the version
  matrix in the cask exactly matches what was built.
- Casks work on Linuxbrew here (verified against Homebrew 7.0.1). A cask whose
  only `on_linux` arches are amd64/arm64 is a fine shape for a Linux-only tool.
- GoReleaser v2 treats `homebrew_casks:` as the current block; the older
  `brews:` (formula-wrapping-a-binary) is on its way out. New tools use casks.

## Formula — two cases

`Formula/<x>.rb`, hand-maintained, bumped with `tap.sh bump <tool> <version>`.

**1. A script with Homebrew-packaged dependencies.** `uff` is a shell script
over `fd`/`fzf`/`ripgrep`. There is nothing to compile and nothing to release a
binary for; a formula that `depends_on` those three and does
`bin.install "uff.sh" => "uff"` is the right and only shape. GoReleaser does not
apply.

**2. Build-from-source, deliberately.** `depends_on "go" => :build` and a
`go build` in `install`. Choose this only when the build must happen on the
user's machine — CGO against local libraries, or per-host build tags. Otherwise
it is strictly worse than a cask for the user: they need the toolchain and they
wait. Prefer the cask.

A source formula still needs its `url` + `sha256` bumped every release. That is
a hand step `bump` automates but cannot remove — one more reason casks win where
they apply.

## Things that do not belong in the tap

- Python/HTML projects with no installable binary (`display-telemetry`) — not a
  brew problem.
- Anything not yet pushed to GitHub. GoReleaser needs a source repo and a
  release to attach artifacts to.
- A tool's formula kept *inside* its own source repo as a second copy. The tap
  is the only truth; a copy is just a thing to forget to bump.
