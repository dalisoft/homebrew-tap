# dalisoft/homebrew-tap

Personal Homebrew tap.

## Install

```sh
brew install dalisoft/tap/<formula>
```

## Formulae

| Formula | Upstream | Version |
|---|---|---|
| `command-code` | CommandCodeAI/command-code | 1.58.1 |
| `cua-driver` | trycua/cua (`cua-driver-rs`) | 0.28.2 |
| `lume` | trycua/cua (`lume`) | 0.5.3 |
| `reason-language-server` | jaredly/reason-language-server | 1.7.13 |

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

Every hour, CircleCI runs `.github/scripts/open-bump-prs.sh`, which checks the
updated formulae and opens a PR for each.
`ci.yml` runs audit/style/livecheck on push/PR.
The cask of Kap GPUI is updated by its own release on CircleCI, which runs
`.github/scripts/update-kap-gpui.sh`: it installs the new version as a test and
commits it directly, without a PR.
