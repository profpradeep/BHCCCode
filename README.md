# BHCCCode Installation Guide

## What is BHCCCode?

BHCCCode is a preconfigured Visual Studio Code environment for learning
and writing software. It provides an isolated editor profile, selected language
support, and managed development tools without changing your normal VS Code
settings. You can open existing project folders, and BHCCCode will not
take ownership of or rewrite those projects merely because you open them.

## Installation

For manual setup, download the archive for your operating system and extract the entire
archive before running the installer. Setup requires internet access and
installs the editor extensions configured by the release maintainer.

## Windows

Run this command in PowerShell to install or update BHCC Code. The script
includes the Windows ZIP and asks before starting setup.

```powershell
& ([scriptblock]::Create((Invoke-RestMethod -UseBasicParsing -Uri 'https://raw.githubusercontent.com/profpradeep/BHCCCode/main/install.ps1' -ErrorAction Stop)))
```

Alternatively, install from the ZIP.

1. Download [BHCC-Code-Windows.zip](https://github.com/profpradeep/BHCCCode/raw/refs/heads/main/BHCC-Code-Windows.zip).
2. Extract all files from the ZIP.
3. Double-click "Install BHCC Code.cmd".
4. Keep the terminal open until setup reports that it finished.

## One-command installation on macOS and Linux

Open Terminal and paste this command. Keep the terminal open for setup
and language selection.

```sh
script="$(curl -qfsSL --proto '=https' --proto-redir '=https' https://raw.githubusercontent.com/profpradeep/BHCCCode/main/install.sh)" && /bin/bash -c "$script"
```

The installer detects your platform, downloads the matching archive and
checks its SHA-256 digest before extraction. If verification fails, retry
later. After setup, open a new terminal and run `bhcc-code doctor`.

## macOS manual installation

1. Download [BHCC-Code-macOS.tar.gz](https://github.com/profpradeep/BHCCCode/raw/refs/heads/main/BHCC-Code-macOS.tar.gz).
2. Extract the entire archive into an empty folder.
3. Double-click "Install BHCC Code.command".
4. Click OK on the security alert

<img src="./images/macos_alert.png" width="200"/>

5. Click on the Apple icon on the top left and select System Settings..
6. Select Privacy & Security on the left, then click on "Open Anyway" next to the "Install BHCC Code.command was blocked ..." message
![Security Setting](./images/security_setting.png)


4. Keep Terminal open until setup reports that it finished.

## Linux manual installation

1. Download [BHCC-Code-Linux.tar.gz](https://github.com/profpradeep/BHCCCode/raw/refs/heads/main/BHCC-Code-Linux.tar.gz).
2. Extract the entire archive into an empty folder.
3. Double-click "Install BHCC Code.desktop".
4. Keep the terminal open until setup reports that it finished. Some desktop
   environments may first ask you to trust or allow launching the file.

## Language support

During interactive installation, select language packs using their numbers or
IDs. Press Enter to accept the default JavaScript/TypeScript support. Use
"all" for every listed language or "none" for no language packs.

## After installation

Open BHCCCode from its desktop shortcut, or run this command in a new
terminal:

    bhcc-code

The downloaded archive and extracted installer folder can be deleted after setup
finishes successfully.

## Building the distribution

Maintainers can build the Windows ZIP, two Unix tarballs and both installers
on Windows, macOS or Linux with Node.js 18.3 or later. Use a trusted Hatch
checkout with --download-base-url support. No npm install
or platform-specific packaging tools are required.

Check out Hatch as a sibling directory named `hatch`, then run from this repo:

```sh
node build.mjs
```

On Windows, `.\build.ps1` runs the same build. To select a different Hatch
checkout use `node build.mjs --hatch-path "/path/to/hatch"` or
`.\build.ps1 -HatchPath "D:\projects\hatch"`. An explicit path takes
precedence over the `HATCH_REPO` environment variable, then the sibling
checkout. Relative overrides resolve from the current working directory.

The build updates `BHCC-Code-Windows.zip`, `BHCC-Code-macOS.tar.gz`,
`BHCC-Code-Linux.tar.gz`, `install.sh` and `install.ps1`. Keep both tarballs
and `install.sh` together in the same revision. The build verifies both
tarball hashes and URLs, checks the
embedded ZIP and SHA-256 digest on every host and runs `-VerifyOnly` on
Windows. It does not install the product or publish files. Keep branding
and the default settings URL in `build.mjs`.

After validating the distribution, the build adds missing top-level keys
from Hatch's default profile to `vscode-profile/settings.json`. Existing BHCC
values win, including entire object and array values. Changed or removed
Hatch defaults do not overwrite or remove existing keys. To adopt a changed
default, remove that key from the BHCC profile before rebuilding. Use a
valid JSON object. The file stays untouched when no keys are missing.
Hatch's enforced security settings still take precedence at runtime.

Run `node --test build.test.mjs` to exercise the build in temporary
directories. Tests locate Hatch via `HATCH_REPO` or the sibling checkout.
