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