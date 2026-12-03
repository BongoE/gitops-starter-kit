# Implementation Plan: Windows Git Bash Quick Start Experience

## Overview

Implement a friction-free Windows Git Bash experience for the gitops-starter-kit by creating shell script alternatives to `make` targets, removing Python dependencies, and restructuring documentation to emphasize Git Bash support. All changes maintain complete backward compatibility with the existing Makefile workflow.

## Tasks

- [x] 1. Create scripts/validate.sh — Shell script alternative to `make validate`
  - Write bash script that validates manifests without make
  - Run `kustomize build` on both overlays (dev and prod)
  - Determine repo root using git rev-parse with fallback to relative paths
  - Use `set -euo pipefail` for strict error handling
  - Print "== <overlay-path>" before each build, "ok" on success
  - Capture and display error output on failure
  - Exit with code 0 on success, non-zero on failure
  - Make script executable (chmod +x)
  - _Requirements: 1.1, 1.2, 1.3, 1.4_

- [ ]* 2. Test scripts/validate.sh in Git Bash
  - Run script on clean repo → verify exit code 0 and "ok" output
  - Run script with intentionally broken manifest → verify exit code non-zero and error output
  - Verify script works in Git Bash on Windows (bash 4.0+)
  - Verify output format matches Makefile validate output
  - _Requirements: 1.3, 1.4_

- [x] 3. Update Makefile validate target
  - Refactor `make validate` to call `./scripts/validate.sh`
  - Keep all other targets unchanged
  - Verify backward compatibility — all Makefile targets still work
  - Maintain identical output and exit codes
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [ ]* 4. Test Makefile validate target consistency
  - Run `make validate` → verify exit code and output identical to `./scripts/validate.sh`
  - Run `make help` → verify validate target is listed
  - Verify all other Makefile targets still work (`make up`, `make down`, `make login`, `make broken-branch`)
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 5. Update README.md quick start section
  - Add dual paths showing both `make` and script alternatives
  - Format: `make up  OR  ./scripts/setup.sh` for each target
  - Show all five targets: up, down, login, validate, broken-branch
  - Add note: "Both paths produce identical results"
  - Add note for Windows: "Git Bash users can use the script path directly"
  - Keep quick start section concise and scannable
  - _Requirements: 2.1, 2.2, 2.3_

- [ ]* 6. Test README.md clarity
  - Verify dual paths are equally prominent (neither path discourages the other)
  - Verify new Windows user can understand they have two options
  - Verify existing user sees familiar `make` path
  - _Requirements: 2.1, 2.2, 2.3_

- [x] 7. Restructure docs/PREREQUISITES.md
  - Add clear section headers: "## Windows: Git Bash (Primary)", "## Windows: WSL2 (Optional)", "## macOS", "## Linux"
  - Under Windows: Git Bash section:
    - Install Git for Windows (includes Git Bash)
    - Install Docker Desktop
    - Install kind (via Chocolatey or direct download)
    - Install kubectl (via Chocolatey or direct download)
    - Install kustomize (via Chocolatey or direct download)
    - Command to verify all tools
  - Under Windows: WSL2 section:
    - State clearly: "WSL2 is optional and not required"
    - Direct to macOS/Linux instructions for use inside WSL2
  - Retain all existing macOS and Linux instructions
  - Add line after tool table: "Git Bash (Git for Windows) is the primary supported Windows path."
  - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [ ]* 8. Test PREREQUISITES.md documentation
  - Verify Git Bash is stated as primary path
  - Verify WSL2 is clearly marked as optional
  - Verify step-by-step instructions are clear for each tool on Git Bash
  - Verify existing macOS/Linux instructions unchanged
  - Have a Windows user (or simulate) follow Git Bash path without confusion
  - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [x] 9. Refactor .kiro/hooks/validate-manifests-on-save.json — Remove Python dependency
  - Replace Python JSON parsing with jq (or bash fallback)
  - Current line uses python3 for JSON parsing
  - New approach: Use jq with sed fallback for robust cross-platform support
  - Replace grep patterns with bash conditional syntax
  - Update help text to reference both `make validate` and `./scripts/validate.sh`
  - Verify graceful fallback if jq not available
  - _Requirements: 4.1, 4.2, 4.3, 4.4_

- [ ]* 10. Test .kiro/hooks/validate-manifests-on-save.json in Git Bash
  - Save a YAML file in manifests/hello/overlays/dev → verify hook triggers and validates
  - Save a YAML file in manifests/hello/overlays/prod → verify hook triggers and validates
  - Verify JSON parsing works with jq available
  - Verify bash fallback works if jq not available
  - Verify hook doesn't require python3
  - Verify error output is clear when overlay fails to build
  - _Requirements: 4.1, 4.2, 4.3, 4.4_

- [x] 11. Checkpoint — Ensure all changes work together
  - Run `make validate` → succeeds with identical output to script
  - Run `./scripts/validate.sh` → succeeds
  - Save a manifest file → verify hook triggers without errors
  - Verify README shows dual paths clearly
  - Verify PREREQUISITES.md positions Git Bash as primary
  - Verify no breaking changes to existing Makefile targets
  - Ask the user if any clarifications are needed before final testing

- [ ]* 12. Integration test — Windows Git Bash end-to-end flow
  - New Windows user follows README quick start
  - User runs `./scripts/setup.sh` (without make)
  - User runs `./scripts/validate.sh` (without make)
  - User modifies a manifest and saves it
  - Hook validates without errors
  - Verify full workflow works without make or python3
  - _Requirements: 1.3, 1.4, 2.1, 2.2, 2.3, 3.1, 3.2, 3.3, 3.4, 4.1, 4.2, 4.3, 4.4, 5.1, 5.2, 5.3, 5.4_

- [ ]* 13. Backward compatibility verification
  - Existing macOS/Linux users run `make validate` → behavior unchanged
  - Existing users experience no changes required to their workflow
  - Verify all Makefile targets produce identical output to previous behavior
  - Verify no new dependencies introduced (except optional jq for hook)
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 14. Final checkpoint — All documentation and code complete
  - All files updated: scripts/validate.sh, README.md, PREREQUISITES.md, Makefile, hook
  - All tests passing
  - No breaking changes
  - Windows Git Bash users have clear, accessible path
  - Existing make users experience no changes
  - Ask the user if any final adjustments needed before merge

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP (though testing is strongly recommended)
- All changes are non-breaking and maintain backward compatibility
- The design emphasizes "single source of truth" — scripts are canonical, Makefile calls scripts
- Python dependency is entirely removed from hooks by using jq (or bash fallback)
- Documentation restructuring makes Git Bash the primary Windows path, reducing friction for beginners
- Each task references specific requirements for full traceability

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1"] },
    { "id": 1, "tasks": ["2", "3"] },
    { "id": 2, "tasks": ["4", "5"] },
    { "id": 3, "tasks": ["6", "7"] },
    { "id": 4, "tasks": ["8", "9"] },
    { "id": 5, "tasks": ["10"] },
    { "id": 6, "tasks": ["11"] },
    { "id": 7, "tasks": ["12", "13"] },
    { "id": 8, "tasks": ["14"] }
  ]
}
```
