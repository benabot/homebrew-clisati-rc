#!/bin/bash
set -euo pipefail
export LC_ALL=C

version=v1.0.0-rc.2
tap=benabot/clisati-rc
cask=$tap/clisati-rc
tap_sha=e4563859fd873a49489337dd2d5fd67d7b2b440c
source="$GITHUB_WORKSPACE/clisati-source"

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $RUNNER_ENVIRONMENT == github-hosted && $RUNNER_ARCH == X64 && $(uname -m) == x86_64 ]] ||
  fail 'Expected a native GitHub-hosted AMD64 runner'
[[ $(id -u) != 0 && $(git -C "$source" rev-parse HEAD) == "$CLISATI_SHA" ]] ||
  fail 'Expected the unprivileged runner and the pinned Clisati checkout'
printf 'Workflow %s, tap %s, Clisati %s (%s)\n' "$GITHUB_SHA" "$tap_sha" "$CLISATI_SHA" "$TARGET"

case "$TARGET" in
  darwin_amd64)
    [[ $(uname -s) == Darwin && $(sw_vers -productVersion) == 15.* ]]
    translated=$(sysctl -in sysctl.proc_translated)
    [[ -z $translated || $translated == 0 ]]
    sw_vers
    gatekeeper=$(spctl --status 2>&1)
    printf 'Gatekeeper: %s\n' "$gatekeeper"
    [[ $gatekeeper == 'assessments enabled' ]] || fail 'Gatekeeper is not enabled on the macOS runner'
    prefix=/usr/local
    offline=--macos-offline
    ;;
  linux_amd64)
    [[ $(uname -s) == Linux ]]
    grep -Fx 'ID=ubuntu' /etc/os-release
    grep -Fx 'VERSION_ID="24.04"' /etc/os-release
    uname -r
    command -v strace
    prefix=/home/linuxbrew/.linuxbrew
    offline=--linux-offline
    ;;
  *)
    fail "Unexpected runner target: $TARGET"
    ;;
esac

work=$(mktemp -d "$RUNNER_TEMP/homebrew-rc2.XXXXXXXX")
mkdir "$work/home" "$work/config" "$work/cache" "$work/logs" "$work/tmp" \
      "$work/reference" "$work/user-home" "$work/user-data"
brew_run() {
  env -i HOME="$work/home" XDG_CONFIG_HOME="$work/config" PATH="$PATH" LC_ALL=C \
    CI=1 NONINTERACTIVE=1 GIT_TERMINAL_PROMPT=0 \
    HOMEBREW_CACHE="$work/cache" HOMEBREW_LOGS="$work/logs" HOMEBREW_TEMP="$work/tmp" \
    HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 \
    HOMEBREW_NO_SUDO=1 "$prefix/bin/brew" "$@"
}
clisati_run() {
  env -i HOME="$work/user-home" XDG_DATA_HOME="$work/user-data" PATH= TERM=dumb LC_ALL=C NO_COLOR=1 \
    "$link" "$@"
}

brew_run --version
[[ $(brew_run --prefix) == "$prefix" ]]
tap_dir="$(brew_run --repository)/Library/Taps/benabot/homebrew-clisati-rc"
caskroom="$(brew_run --caskroom)/clisati-rc"
stage="$caskroom/${version#v}"
link="$prefix/bin/clisati"
for path in "$tap_dir" "$caskroom" "$link"; do
  if [[ -e $path || -L $path ]]; then
    fail "Expected an unused path: $path"
  fi
done

brew_run tap "$tap"
remote=$(git -C "$tap_dir" remote get-url origin)
[[ ${remote%.git} == 'https://github.com/benabot/homebrew-clisati-rc' ]]
[[ $(git -C "$tap_dir" rev-parse HEAD) == "$tap_sha" ]] || fail 'Public tap HEAD differs from the RC2 commit'
[[ -z $(git -C "$tap_dir" status --porcelain) ]]
if brew_run fetch --cask "$cask" > "$work/untrusted.log" 2>&1; then
  fail 'Homebrew unexpectedly allowed an untrusted Cask'
fi
cat "$work/untrusted.log"
grep -Eiq 'untrusted|not trusted|requires? explicit trust' "$work/untrusted.log"
brew_run trust --cask "$cask"
brew_run trust --json=v1 | tee "$work/trust.json" |
  jq -e --arg cask "$cask" '.casks == [$cask] and .taps == [] and .formulae == [] and .commands == []'

brew_run fetch --cask --force --verbose "$cask"
archive=$(brew_run --cache --cask "$cask")
[[ $archive == "$work/cache/downloads/"*--"clisati_${version}_${TARGET}.tar.gz" && -f $archive ]]
printf '%s  %s\n' "$ARCHIVE_SHA256" "$archive" | shasum -a 256 -c
tar -xzf "$archive" -C "$work/reference"

brew_run install --cask "$cask"
[[ -L $link && $link -ef "$stage/clisati" && -x "$stage/clisati" ]]
for file in clisati LICENSE README.md THIRD_PARTY_NOTICES.md; do
  [[ -f "$stage/$file" && ! -L "$stage/$file" ]]
  cmp "$stage/$file" "$work/reference/$file"
done
printf 'Installed binary and three documents match the verified archive\n'

if [[ $TARGET == darwin_amd64 ]]; then
  quarantine=$(xattr -p com.apple.quarantine "$stage/clisati") ||
    fail 'The installed macOS executable has no Homebrew quarantine attribute'
  [[ -n $quarantine ]] || fail 'The Homebrew quarantine attribute is empty'
  printf 'Homebrew quarantine before first execution: %s\n' "$quarantine"
fi
reported_version=$(clisati_run --version)
printf '%s\n' "$reported_version"
[[ $reported_version == "clisati version $version (SHA $CLISATI_SHA)" ]]

if [[ $TARGET == darwin_amd64 ]]; then
  bash "$source/scripts/apple-verify.sh" binary "$stage/clisati" \
    EF4D1D611D8DE615E15D5481B81DF2BBC3876CD0 3Q33594A3N x86_64
  codesign --verify --strict --check-notarization --verbose=2 "$stage/clisati"
fi
python3 -B - "$source" "$stage/clisati" "$TARGET" "$CLISATI_SHA" <<'PY'
from pathlib import Path
import sys

source = Path(sys.argv[1])
sys.path.insert(0, str(source / ".github" / "scripts"))
from snapshot import verify_binary

verify_binary(Path(sys.argv[2]), sys.argv[3], sys.argv[4], False, "1.27.5", source_root=source)
PY

python3 -B "$source/testdata/install_smoke.py" "$link" "$version" "$CLISATI_SHA" "$offline"

# Keep a separate set of synthetic data across the actual Homebrew uninstall.
clisati_run train <<< 'pwd' | grep -Fx 'Correct answers: 1/1'
clisati_run stats | grep -F 'Completed exercises: 1'
clisati_run prefs --language fr
data="$work/user-data/clisati"
shasum -a 256 "$data/progress.json" "$data/preferences.json" > "$work/data.sha256"
brew_run uninstall --cask "$cask"
[[ ! -e $link && ! -L $link && ! -e $stage && ! -L $stage ]]
shasum -a 256 -c "$work/data.sha256"
printf 'PASS %s: public Cask, pinned archive, offline session, and data preserved after uninstall\n' "$TARGET"
