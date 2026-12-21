<img width="300" height="300" alt="Migration Merlin Logotype" src="assets/migration-merlin-logo.png" />

# MigrationMerlin

USMT-based Windows user-profile migration toolkit with TUI, batch wrappers, and a robust test suite.

[![CI](https://img.shields.io/github/actions/workflow/status/supermarsx/migration-merlin/ci.yml?branch=main&label=CI&style=flat-square)](https://github.com/supermarsx/migration-merlin/actions/workflows/ci.yml)
[![Version](https://img.shields.io/badge/version-26.6-blue?style=flat-square)](version)
[![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square)](license.md)
![Built with PowerShell](https://img.shields.io/badge/built%20with-PowerShell-5391FE?style=flat-square&logo=powershell&logoColor=white)

**[Operator handbook with screenshots](https://supermarsx.github.io/migration-merlin/)** · [Source documentation](docs/index.html)

> **Before a live migration:** do not use unattended cleanup, rely on dry-run or verification as proof, or supply real encryption keys on version 26.6. Read the [verified limitations](https://supermarsx.github.io/migration-merlin/#validation) before using the examples below.

Rolling release · [latest release](https://github.com/supermarsx/migration-merlin/releases/latest)

## What it does

Migration Merlin wraps Microsoft’s ScanState and LoadState tools for Windows user-profile migrations. Its keyboard-driven menu separates work on the old and new PCs. It is not a disk cloner, application installer or backup.

## Start with a rehearsal

Use two disposable Windows PCs with synthetic users and an unused, dedicated store. Review the [operator handbook](https://supermarsx.github.io/migration-merlin/#start) before running privileged steps. For a read-only introduction, [tour the console](https://supermarsx.github.io/migration-merlin/#tour) or inspect the commands locally without running them:

```powershell
Get-Help .\scripts\source-capture.ps1 -Full
Get-Help .\scripts\destination-setup.ps1 -Full
Get-Help .\scripts\post-migration-verify.ps1 -Full
```

| Where | Stage | What to check |
| --- | --- | --- |
| New PC | [Prepare the destination](https://supermarsx.github.io/migration-merlin/#setup) | Empty dedicated folder, no share/rule collision, restricted permissions |
| Old PC | [Select and capture](https://supermarsx.github.io/migration-merlin/#capture) | Intended users and rules, matching native log, independent backup |
| New PC | [Restore](https://supermarsx.github.io/migration-merlin/#restore) | Correct run and destination accounts; inspect the native result |
| New PC | [Verify](https://supermarsx.github.io/migration-merlin/#verify) | Independent source/target content and exclusion checks |
| Both | [Retention and recovery](https://supermarsx.github.io/migration-merlin/#recover) | Keep both originals and backups until acceptance; no unattended cleanup |

## Interfaces and tests

The entry point is `MigrationMerlin.bat`. The [interface reference](https://supermarsx.github.io/migration-merlin/#interfaces) covers the menu, numbered batch wrappers, PowerShell scripts and data paths. Shared modules live in `modules/`; optional migration rules are in `config/`.

On a disposable Windows test host with Pester 5, run `pwsh -File tests\Run-Tests.ps1`. The test suite is separate from the optional Windows Sandbox harness. Passing unit tests is not proof of an end-to-end migration. Read the [verified limitations](https://supermarsx.github.io/migration-merlin/#validation) and [troubleshooting guide](https://supermarsx.github.io/migration-merlin/#troubleshoot).

## Releases and license

[Release ZIPs](https://github.com/supermarsx/migration-merlin/releases) use `YY.N` versioning. Packaging changes on `main` use the rolling release workflow; handbook-only changes deploy documentation without producing a new program release. Project code: [MIT](license.md). [Microsoft USMT documentation](https://learn.microsoft.com/en-us/windows/deployment/usmt/usmt-overview).
