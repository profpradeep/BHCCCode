# BHCCCode Installation Guide

## What is BHCCCode?

BHCCCode is a preconfigured Visual Studio Code environment for learning
and writing software. It provides an isolated editor profile, selected language
support, and managed development tools without changing your normal VS Code
settings. You can open existing project folders, and BHCCCode will not
take ownership of or rewrite those projects merely because you open them.

## Installation

### Windows

1. Open Powershell - Tap the [Windows key](./images/windows_key.jpg), type `Powershell`, then hit Enter
1. Copy and Paste the following command into the Powershell window and hit Enter:
```powershell
& ([scriptblock]::Create((Invoke-RestMethod -UseBasicParsing -Uri 'https://raw.githubusercontent.com/profpradeep/BHCCCode/main/install.ps1' -ErrorAction Stop)))
```

## macOS and Linux
1. Open terminal  
    On macOS, Hold the [Command key](./images/macos_cmd_key.jpg) and tap the Spacebar to open the Spotlight search window, then type `terminal` and hit Enter.

1. Copy and Paste the following command into the terminal and hit Enter:
```sh
script="$(curl -qfsSL --proto '=https' --proto-redir '=https' https://raw.githubusercontent.com/profpradeep/BHCCCode/main/install.sh)" && /bin/bash -c "$script"
```
## Language support

During installation, select language packs using their numbers or
IDs. Press Enter to accept the default JavaScript/TypeScript support. You can type `1,2` to install languages 1 & 2. Use "all" for every listed language or "none" for no language packs. 

## After installation

Open BHCCCode from its desktop shortcut, or run this command in a new
terminal:

    bhcc-code


<details>
<summary><big><big>&nbsp;Building the installers and archives</big></big></summary>
<p>

From the BHCCCode repository root, use Node.js 18+ and Git to build from the pinned [Hatch commit](https://github.com/pradeepselvakumar/hatch/commit/0d39d9d7c1a7b461600c6283f8c01ff9c0614141). The build fetches a temporary checkout and removes it afterward.

```sh
node scripts/build.mjs
```

In PowerShell, you can also run `.\scripts\build.ps1`. Both commands update
`install.ps1` and `install.sh` in the root and write the Windows ZIP and
macOS and Linux tarballs to `artifacts/`.

Use `node scripts/build.mjs --latest` or `.\scripts\build.ps1 -Latest` to try the current Hatch main branch without changing the pin in `scripts/hatch-source.mjs`. Both remote modes print the exact commit.

For an offline build, pass `--hatch-path PATH` (PowerShell `-HatchPath PATH`) or set `HATCH_REPO`. An explicit path takes precedence over the environment. `--latest` ignores the environment and cannot be combined with an explicit path. Run `node --test scripts/build.test.mjs` to verify the build. Set `HATCH_REPO` to run only the local checks.

</details>
