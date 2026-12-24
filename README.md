# dalisoft/homebrew-tap

Personal Homebrew tap.

## Install

```sh
brew install dalisoft/tap/<formula>
```

## Formulae

| Formula | Upstream |
|---|---|
| `command-code` | CommandCodeAI/command-code |
| `cua-driver` | trycua/cua (`cua-driver-rs`) |
| `lume` | trycua/cua (`lume`) |
| `reason-language-server` | jaredly/reason-language-server |

## Casks

| Cask | Upstream | Installs |
|---|---|---|
| `kap-gpui` | [dalisoft/kap-gpui](https://github.com/dalisoft/kap-gpui) | `Kap.app`; conflicts with the official `kap` cask |

```sh
brew install --cask dalisoft/tap/kap-gpui
```

## Uninstall

Formulae have no `zap` stanza (cask-only by Homebrew design). Full removal:

```sh
brew uninstall --force <formula>
```

User data lives outside the keg (`~/.commandcode`,
`~/.cua-driver`, `~/.local/share/lume`) —
see each formula's `caveats`.

## CI

Everything runs on CircleCI (`.circleci/config.yml`):

- Each push runs `scripts/check.sh`: style, audit and livecheck.
- Every hour, `scripts/open-bump-prs.sh` checks the updated formulae and opens a
  PR for each.
- The same job looks for a new release of Kap GPUI and puts it on a branch. A Mac
  then installs it as a test and moves `master` to it, without a PR.
