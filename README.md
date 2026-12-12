# protocortex/homebrew-tap

Homebrew tap for [LIAM](https://github.com/protocortex/liam), bi-temporal memory for AI agents.
Apple Silicon macOS only, like LIAM itself.

## Install

```sh
brew tap protocortex/tap
brew install liam              # prebuilt binaries from the latest tagged release
brew install --HEAD liam       # builds liam's main branch from source with cargo
```

See [Trust the tap](#trust-the-tap) if Homebrew refuses to load the formula.

Both install `liamd` (the daemon) and `liam` (the CLI). The HEAD build needs only Rust, and
downloads the ONNX Runtime library while it builds.

The stable formula points at the release archive
`liam-vX.Y.Z-aarch64-apple-darwin-netinstall.tar.gz` and its published sha256. Until a newer
tag is cut it is the latest release, which can be older than main.

## Trust the tap

Recent Homebrew versions (checked on 7.0.12) refuse to load formulae from a tap you have not
trusted. Trust is stored in `~/.homebrew/trust.json`, or in `$XDG_CONFIG_HOME/homebrew/trust.json`
when that variable is set. Official taps are always trusted.

- `brew install protocortex/tap/liam` trusts only that formula. A later `brew upgrade liam` by short
  name then works. Without that, Homebrew stops with `Refusing to load formula ... from untrusted
  tap` and names the command to run.
- `brew tap protocortex/tap` alone does not trust anything. After it, `brew info liam` is refused
  until you run `brew trust --formula protocortex/tap/liam`.
- `brew trust protocortex/tap` trusts the whole tap, including formulae added later. The `--tap`
  flag is optional.
- `brew trust` lists what you trust. `brew untrust protocortex/tap` and
  `brew untrust --formula protocortex/tap/liam` remove an entry.

## After install

Install never downloads the model. Run `liam setup` to finish. It prepares `~/.liam`, the key and
the background job, and adds the Claude Code plugin when `claude` is installed. Then point an MCP
client at `liamd proxy`. liam runs without an embedding model by default. `liam setup --with-model`
downloads the arctic model and turns it on.

## Upgrade

```sh
brew update
brew upgrade liam
```

`brew upgrade --fetch-HEAD liam` rebuilds a HEAD install from the latest main. Your
`~/.liam` is never touched.

After an upgrade from v0.1, run `liam setup` once. It writes `provider = "local"` into a
`liam.toml` that names no provider when the store was built with the arctic model, so recall
keeps using it.

## Uninstall

Remove liam before you remove the formula. An MCP client that starts `liamd proxy` sets liam up
again, so do this first:

```sh
liam uninstall            # removes liam, keeps your data in ~/.liam
liam uninstall --purge    # removes everything, including the key
brew uninstall liam
brew untap protocortex/tap
```

## Maintainers

Do not edit the stable `url` or `sha256` by hand. A release of LIAM opens a pull request here that
rewrites them from the release's `SHA256SUMS` with `.github/scripts/bump-formula.sh`. See
[docs/release-automation.md](docs/release-automation.md) for the flow, the credentials it needs, and
how to run it by hand. The checks are in `.github/workflows/tests.yml` (syntax, the bump script,
and an install of the stable build on two macOS versions) and `.github/workflows/head.yml` (the
slow HEAD build).

## Security

See [SECURITY.md](SECURITY.md).
