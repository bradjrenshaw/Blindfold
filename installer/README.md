# Blindfold Installer

The Blindfold Installer is [Loadstone](https://github.com/bradjrenshaw/loadstone)
built with `profile.json` baked in: a single-mod profile that opens straight
to Blindfold's page (Install/Update, Uninstall, Settings, Launch game) and
resolves packages only from the Loadstone registry. Everything it does comes
from `../loadstone-packages/blindfold.json`, so changing what gets installed
where is a manifest change, not installer code.

Self-update: a single-mod build checks Blindfold's latest release and
offers its own platform's installer when that was built from a newer
Loadstone. The release scripts pass every installer build on hand to
`loadstone package --installer`, so a release should be packaged with both
`BlindfoldInstaller.exe` and `BlindfoldInstaller.dmg` in the repo root:
build the other platform's first (`build_release_macos.sh vX.Y.Z
--installer-only` on a Mac, or the Windows script) and copy it over. On
macOS the app updates itself in place (installing from the new disk image)
once it has been copied out of the disk image, typically into Applications;
run from inside the image or from a read-only copy, it says to move it
first.

## Building

Releases are cut by CI: in the Actions tab, run **Release** with the
version (after stamping `src/lovely.toml` and writing `changes-latest.md`).
`.github/workflows/release.yml` builds the zips, has Loadstone's reusable
`build-installer.yml` build `BlindfoldInstaller.exe` and
`BlindfoldInstaller.dmg` from the chosen Loadstone ref, packages
`loadstone-release.json` with both, and publishes the release. The macOS
installer is signed with the Developer ID and notarized by Apple from the
repository's `MACOS_*` secrets. Tick **dry-run** to build everything and
publish nothing.

For local builds, both release scripts build it from a Loadstone checkout next to this repo
(`../loadstone`, or `$LOADSTONE_REPO`):

- **macOS** (`scripts/build_release_macos.sh`): Loadstone's
  `scripts/build_macos_app.sh --profile installer/profile.json --name
  "Blindfold Installer"` produces a universal, statically linked
  `Blindfold Installer.app` in `BlindfoldInstaller.dmg`. A local build is
  ad-hoc signed, so Gatekeeper blocks a downloaded copy of it; set
  `LOADSTONE_SIGN_IDENTITY` and the `LOADSTONE_NOTARY_*` variables (see
  Loadstone's script) for a Developer ID signed, notarized one. The first run builds a static wxWidgets
  (cached under `~/Library/Caches/loadstone`).
- **Windows** (`scripts/build_release.ps1`): Loadstone's CMake build from a
  Visual Studio developer prompt, with static wxWidgets at
  `$env:LOADSTONE_WX_STATIC`, `-DLOADSTONE_EMBED_PROFILE=installer\profile.json`
  and `-DLOADSTONE_APP_NAME=BlindfoldInstaller`, giving
  `BlindfoldInstaller.exe`.

To try a profile without rebuilding, put it next to a Loadstone executable
as `loadstone.json` (on macOS, in `Loadstone.app/Contents/MacOS/`).
