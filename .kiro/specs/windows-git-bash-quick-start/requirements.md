# Requirements Document

## Feature: Windows Git Bash Quick Start Experience

## Introduction

The gitops-starter-kit currently assumes developers have access to `make` and `python3`, which are not standard on Windows. Career transitioners and beginners on Windows laptops using Git Bash need a smooth, friction-free quick start experience that works without these tools. This feature improves accessibility by providing direct shell script alternatives to `make` targets and clarifying that Git Bash with Docker Desktop is a fully supported path.

## Glossary

- **Git Bash**: GNU Bash shell that runs on Windows as part of Git for Windows. Compatible with standard POSIX shell scripts.
- **Makefile Target**: A named task in the Makefile (e.g., `make up`, `make validate`).
- **Shell Script Alternative**: A `.sh` file in `scripts/` that replicates a Makefile target's functionality.
- **Kustomize Build**: The process of running `kustomize build` on dev and prod overlays to validate manifests.

## Requirements

### Requirement 1: Create Shell Script Alternative to `make validate`

**User Story:** As a Windows Git Bash user, I want to validate manifests locally without installing `make`, so that I can verify changes before committing.

#### Acceptance Criteria

1. WHEN a user runs `./scripts/validate.sh` from the repo root, THE System SHALL run `kustomize build` on both `manifests/hello/overlays/dev` and `manifests/hello/overlays/prod`.
2. WHEN both overlays build successfully, THE System SHALL print "ok" for each overlay and exit with status code 0.
3. WHEN any overlay fails to build, THE System SHALL print the error messages and exit with a non-zero status code.
4. THE System SHALL execute successfully in Git Bash on Windows (bash 4.0+).

---

### Requirement 2: Update README Quick Start to Show Both Paths

**User Story:** As a Windows Git Bash user reading the README, I want to see that I can run `./scripts/setup.sh` directly, so that I know there are alternatives to `make`.

#### Acceptance Criteria

1. THE README.md "Quick start" section SHALL show both paths for every target: `make up` OR `./scripts/setup.sh`, `make down` OR `./scripts/teardown.sh`, `make login` OR `./scripts/argocd-login.sh`, `make validate` OR `./scripts/validate.sh`, `make broken-branch` OR `./scripts/create-broken-branch.sh`.
2. THE README.md SHALL indicate that both paths produce identical results.
3. THE README.md wording SHALL be clear and accessible to beginners unfamiliar with `make`.

---

### Requirement 3: Document Git Bash as Primary Windows Path in PREREQUISITES

**User Story:** As a Windows user considering whether this kit works on my laptop, I want clear documentation that Git Bash is the supported path and WSL2 is optional.

#### Acceptance Criteria

1. THE Document (docs/PREREQUISITES.md) SHALL state that Git Bash on Windows (from Git for Windows) with Docker Desktop is the primary supported path for Windows users.
2. THE Document SHALL clarify that WSL2 is optional and not required for Windows users.
3. THE Document SHALL provide a step-by-step installation path for Git Bash users (Git for Windows, Docker Desktop, kind, kubectl, kustomize).
4. THE Document SHALL retain all existing prerequisite information for other platforms (macOS, Linux, WSL2).

---

### Requirement 4: Remove Python Dependency from Validation Hook

**User Story:** As a Windows Git Bash user, I want file-save validation to work without `python3`, so that validation works seamlessly in my environment.

#### Acceptance Criteria

1. THE Hook (`.kiro/hooks/validate-manifests-on-save.json`) SHALL parse the input file path without invoking `python3`.
2. THE Hook command SHALL use only standard bash string operations to determine which overlay to validate.
3. WHEN a YAML file is saved in `manifests/hello/overlays/dev`, THE Hook SHALL run `kustomize build manifests/hello/overlays/dev`.
4. WHEN a YAML file is saved in `manifests/hello/overlays/prod`, THE Hook SHALL run `kustomize build manifests/hello/overlays/prod`.

---

### Requirement 5: Maintain Backward Compatibility with Existing Makefile

**User Story:** As an existing user of the kit, I want all current `make` targets to continue working exactly as before, so that my workflow is unaffected.

#### Acceptance Criteria

1. THE Makefile SHALL retain all existing targets: `make up`, `make down`, `make login`, `make validate`, `make broken-branch`.
2. ALL Makefile targets SHALL produce identical behavior to their current implementation.
3. NO Makefile functionality SHALL be removed or modified.
4. EXISTING users with `make` installed SHALL experience no changes to their workflow.

---

## Summary

This feature provides Windows Git Bash users with shell script alternatives to common `make` targets, clarifies platform support in documentation, removes the python3 dependency from validation hooks, and maintains complete backward compatibility with the existing Makefile-based workflow.
