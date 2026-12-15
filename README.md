# Clisati release candidate tap

Clisati is an offline terminal trainer for shell commands and keyboard
shortcuts. This tap packages [Clisati v1.0.0-rc.2](https://github.com/benabot/clisati/releases/tag/v1.0.0-rc.2)
for macOS and Linux on ARM64 and x86-64.

## Install

Once the Cask is published in this tap, run:

```sh
brew install --cask benabot/clisati-rc/clisati-rc
clisati --version
clisati train
```

If Homebrew prompts for trust, trust the individual Cask, then repeat the
install command. Use the same fully qualified name for upgrades and removal.

```sh
brew trust --cask benabot/clisati-rc/clisati-rc
brew upgrade --cask benabot/clisati-rc/clisati-rc
brew uninstall --cask benabot/clisati-rc/clisati-rc
```

Homebrew checks each download against the Cask's SHA-256. The four archives
share the same [GitHub Actions attestation](https://github.com/benabot/clisati/attestations/81532417).
See the [compatibility matrix](https://github.com/benabot/clisati/blob/dev/docs/COMPATIBILITY.md)
for tested systems. Homebrew has [separate platform requirements](https://docs.brew.sh/Support-Tiers).

Stable releases use the separate `benabot/tap` tap. Both Casks install the
`clisati` command. Uninstall the current Cask before switching channels in
the same Homebrew prefix.

## Report a problem

Use [Clisati issues](https://github.com/benabot/clisati/issues) and include
your OS, architecture, Homebrew version and error message. Report
vulnerabilities through the [Clisati security policy](https://github.com/benabot/clisati/security/policy).

The files in this tap use the [MIT license](LICENSE).
