# Design Document: Windows Git Bash Quick Start Experience

## Overview

This design provides a Windows Git Bash-first experience for the gitops-starter-kit by eliminating the dependency on `make` and `python3`, which are not standard on Windows systems. The solution creates shell script alternatives that mirror Makefile functionality, restructures documentation to highlight dual paths (make vs. scripts), and removes the Python dependency from validation hooks.

The design maintains complete backward compatibility: all existing `make` targets continue to work unchanged, and users with `make` installed experience no changes to their workflow.

---

## Architecture

### Core Principles

1. **Script-first for Windows, make-first for Unix**: Makefile targets invoke scripts. Scripts are standalone and can be called directly. Both paths produce identical results.
2. **No new dependencies**: All implementations use only bash (available in Git Bash 4.0+) and tools already required (kustomize, kubectl, docker, kind).
3. **Single source of truth**: Each Makefile target calls a corresponding script. The script is the canonical implementation.
4. **Documentation mirrors implementation**: README and PREREQUISITES.md show both paths equally prominently.
5. **Hook-level Python removal**: The validation hook uses only bash string operations.

### Deployment Flow

```
User executes:
  make validate        OR        ./scripts/validate.sh
        ↓                               ↓
  Makefile reads target         Shell script executes
        ↓                               ↓
  Makefile calls script          Runs kustomize build
        ↓                               ↓
  ./scripts/validate.sh          Returns exit code
        ↓                               ↓
  Identical output & exit code ←--------┘
```

---

## Components and Interfaces

### 1. Shell Scripts

#### Location
```
scripts/
  setup.sh              (existing, unchanged)
  teardown.sh           (existing, unchanged)
  argocd-login.sh       (existing, unchanged)
  create-broken-branch.sh (existing, unchanged)
  validate.sh           (new, matches make validate)
```

#### `scripts/validate.sh` (New)

**Purpose**: Validate kustomize manifests without make.

**Interface**:
```bash
./scripts/validate.sh
```

**Behavior**:
- Runs `kustomize build` on both `manifests/hello/overlays/dev` and `manifests/hello/overlays/prod`
- Prints `== <overlay-path>` and `ok` for each successful build
- Captures and prints error output if any build fails
- Exits with code 0 if all builds succeed
- Exits with code 1 if any build fails

**Implementation Strategy**:
- Use bash loop over overlay paths
- Redirect stdout to `/dev/null` for successful builds (only show "ok")
- Capture stderr for failed builds and display it
- Use `set -euo pipefail` for safety
- Determine repo root using `git rev-parse --show-toplevel` or relative path resolution

**Error Handling**:
- If kustomize is not installed, error message will naturally flow through and exit non-zero
- If a kustomization.yaml is malformed, kustomize error output is displayed
- Exit code signals success/failure to CI and hooks

**Example Output**:
```
== manifests/hello/overlays/dev
ok
== manifests/hello/overlays/prod
ok
```

**Example Failure Output**:
```
== manifests/hello/overlays/dev
ok
== manifests/hello/overlays/prod
error: kustomization.yaml: bad path reference '../../bases'
```

#### Makefile Updates (Minimal)

The existing `validate` target already calls the scripts directory pattern. No changes needed. The Makefile invocation of a script is the established pattern.

**Current Makefile**:
```makefile
validate:      ## Build every kustomization to catch YAML mistakes before Argo CD does
	@for d in manifests/hello/overlays/dev manifests/hello/overlays/prod; do echo "== $$d"; kustomize build $$d >/dev/null && echo ok; done
```

**New Makefile** (refactored for consistency):
```makefile
validate:      ## Build every kustomization to catch YAML mistakes before Argo CD does
	./scripts/validate.sh
```

This change:
- Makes the Makefile consistent with the pattern of `up`, `down`, `login`, and `broken-branch` (all call scripts)
- Allows users to call `./scripts/validate.sh` directly
- Produces identical output

---

### 2. Documentation Restructuring

#### `README.md` Quick Start Section

**Current Structure**:
```markdown
make up        # kind cluster + Argo CD + root Application
make login     # prints the admin password, port-forwards the UI to https://localhost:8080
```

**New Structure** (dual paths):
```markdown
make up  OR  ./scripts/setup.sh        # kind cluster + Argo CD + root Application
make down  OR  ./scripts/teardown.sh   # delete the cluster
make login  OR  ./scripts/argocd-login.sh  # prints admin password, port-forwards UI to https://localhost:8080
make validate  OR  ./scripts/validate.sh   # validate manifests locally
make broken-branch  OR  ./scripts/create-broken-branch.sh  # create troubleshooting branch
```

**Formatting Considerations**:
- Use consistent "OR" language (capitalized for clarity)
- Keep commands inline and easy to copy-paste
- Add a note: "Both paths produce identical results."
- Indent or table format for readability

**Recommended Layout**:
```markdown
## Quick start (about 5 minutes after prerequisites)

make up        # or: ./scripts/setup.sh
make login     # or: ./scripts/argocd-login.sh

Both paths produce identical results. Windows Git Bash users can use the script path 
directly without installing make. See all commands: make help or docs/PREREQUISITES.md
```

#### `docs/PREREQUISITES.md` Restructuring

**Current Structure**:
- Lists four required tools
- One line: "Windows users: run everything from WSL2"

**New Structure** (Git Bash primary):

Create three sections:
1. **All Platforms** — common prerequisites
2. **Windows: Git Bash (Primary Path)** — step-by-step for Git Bash on Windows
3. **Windows: WSL2 (Optional)** — clarifies WSL2 is not required
4. **macOS and Linux** — existing instructions

**Content by Section**:

- **All Platforms**: Docker Desktop/Podman, kubectl, kustomize versions
- **Windows: Git Bash**: 
  - Install Git for Windows (includes Git Bash)
  - Install Docker Desktop
  - Install kind (via Chocolatey or direct download)
  - Install kubectl (via Chocolatey or direct download)
  - Install kustomize (via Chocolatey or direct download)
  - Verify: command-line check
- **Windows: WSL2 (Optional)**:
  - "If you prefer WSL2, follow the macOS/Linux path above inside WSL2"
  - "WSL2 is not required"
  - "Git Bash is the primary supported Windows path"
- **macOS**: existing instructions
- **Linux**: existing instructions

**Tone**: Explicitly state that Git Bash is fully supported and primary. Reduce friction for beginners on Windows by not forcing WSL2.

---

### 3. Validation Hook Refactoring

#### File: `.kiro/hooks/validate-manifests-on-save.json`

**Current Approach**:
```bash
FILE=$(echo "$KIRO_HOOK_INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('file',''))")
```

**Problem**: Requires python3, not available on Windows by default.

**New Approach**: Use pure bash string operations with graceful fallback.

**Implementation Strategy**:

1. Try jq for JSON parsing (if available)
2. Fall back to sed for pure bash parsing
3. Exit gracefully if no file path extracted

**Option A: Using `jq` (Preferred)**:
```bash
FILE=$(echo "$KIRO_HOOK_INPUT" | jq -r '.file' 2>/dev/null || echo "")
```

**Option B: Pure Bash (Fallback)**:
```bash
# Extract file path from JSON using bash string operations
FILE=$(echo "$KIRO_HOOK_INPUT" | sed -n 's/.*"file":"\([^"]*\)".*/\1/p')
```

**Recommended**: Use `jq` with fallback to pure bash. `jq` is a standard JSON processor and not intrusive (unlike python3).

**New Hook Logic**:

Replace the Python line with:
```bash
FILE=$(echo "$KIRO_HOOK_INPUT" | jq -r '.file' 2>/dev/null || \
       echo "$KIRO_HOOK_INPUT" | sed -n 's/.*"file":"\([^"]*\)".*/\1/p' || \
       echo "")
```

Replace grep pattern matching with bash `[[` syntax throughout the hook.

**Key Changes**:
- Replace Python JSON parsing with jq (or bash fallback)
- Use bash pattern matching `[[ ]]` instead of grep for portability
- Keep all other logic identical
- Update help text to show both `make validate` and `./scripts/validate.sh`

**Compatibility**:
- Works in Git Bash on Windows
- Works in macOS/Linux bash
- Gracefully degrades if jq not available (uses sed)
- No Python dependency

---

## Data Models

No new data models introduced. The design operates entirely on existing shell script patterns and configuration formats.

---

## Implementation Approach

### File-by-File Changes

#### 1. `scripts/validate.sh` (New File)
- Create new shell script that replicates make validate behavior
- Use bash 4.0+ compatible syntax
- Handle errors explicitly
- Provide clear output

#### 2. `Makefile`
- Change `validate` target to call `./scripts/validate.sh`
- All other targets unchanged
- Keep consistent pattern across all targets

#### 3. `README.md`
- Add "OR" paths showing script alternatives in quick start
- Add note about both paths producing identical results
- Keep Windows-specific guidance minimal in quick start (defer to PREREQUISITES)

#### 4. `docs/PREREQUISITES.md`
- Restructure to show Git Bash as primary Windows path
- Add step-by-step installation for Git Bash
- Clarify WSL2 is optional
- Retain existing macOS/Linux instructions

#### 5. `.kiro/hooks/validate-manifests-on-save.json`
- Replace Python JSON parsing with jq (or pure bash fallback)
- Use bash pattern matching instead of grep for portability
- Update help text to reference both paths

### Implementation Sequence

1. **Phase 1**: Create and test `scripts/validate.sh`
   - Write script with error handling
   - Test in Git Bash on Windows
   - Verify output matches Makefile
   - Verify exit codes

2. **Phase 2**: Update Makefile
   - Change `validate` target to call script
   - Verify `make validate` still works
   - Verify output identical

3. **Phase 3**: Update documentation
   - Restructure README quick start
   - Restructure PREREQUISITES.md
   - Add clarity about Git Bash support

4. **Phase 4**: Refactor validation hook
   - Remove Python dependency
   - Test JSON parsing in both jq and bash modes
   - Verify on-save validation works

---

## Error Handling

### Script Execution Errors

**validate.sh**:
- If kustomize not found: bash command error flows through, exit non-zero
- If kustomization.yaml invalid: kustomize outputs error, exit non-zero
- If overlay directory missing: kustomize outputs error, exit non-zero

**All scripts**:
- Use `set -euo pipefail` for strict error handling
- Exit non-zero on any failure
- Output is captured by CI/CD and displayed to user

### Hook Errors

**Validation hook**:
- If file path extraction fails: exit 0 (graceful no-op)
- If git rev-parse fails: fall back to relative path
- If kustomize fails: display error and exit 1
- If jq fails: fall back to sed parsing

---

## Testing Strategy

### Unit Tests

**Script validation**:
1. Test `scripts/validate.sh` with valid manifests → exit code 0, output shows "ok"
2. Test `scripts/validate.sh` with one broken manifest → exit code 1, output shows error
3. Test `scripts/validate.sh` works in Git Bash on Windows (bash 4.0+)
4. Test Makefile `make validate` produces identical output to `./scripts/validate.sh`

**Hook validation**:
1. Test hook JSON parsing with jq available
2. Test hook JSON parsing without jq (bash fallback)
3. Test hook overlay detection for dev/prod/base/unknown
4. Test hook runs kustomize build on correct overlays

**Documentation**:
1. Verify README shows both paths clearly
2. Verify PREREQUISITES.md shows Git Bash as primary
3. Verify PREREQUISITES.md clarifies WSL2 is optional

### Integration Tests

1. Run `make up` → verify cluster starts
2. Run `./scripts/setup.sh` → verify identical result
3. Modify a manifest → save it → verify hook triggers
4. Run `make validate` → verify all manifests build
5. Run `./scripts/validate.sh` → verify identical output

### Verification Checklist

- [ ] `scripts/validate.sh` exists and is executable
- [ ] `./scripts/validate.sh` runs without errors on clean repo
- [ ] Exit code is 0 when manifests are valid
- [ ] Exit code is 1 when manifests are invalid
- [ ] Output format matches Makefile output
- [ ] Hook runs without Python
- [ ] Hook correctly identifies overlay from file path
- [ ] All Makefile targets continue to work
- [ ] README shows dual paths clearly
- [ ] PREREQUISITES.md mentions Git Bash as primary
- [ ] Git Bash users can follow the script path independently

---

## Backward Compatibility

### Makefile Preservation

- All existing targets (`up`, `down`, `login`, `broken-branch`) remain unchanged
- Behavior identical for all users with `make` installed
- No breaking changes to target names, options, or output

### Script Interface Stability

- Scripts already exist and have stable interfaces
- New `scripts/validate.sh` follows the same pattern
- No changes to existing script signatures

### Documentation Coexistence

- README shows both paths side-by-side, neither is "primary"
- Existing users see familiar `make up` alongside `./scripts/setup.sh`
- PREREQUISITES.md addition does not remove existing instructions

### Hook Compatibility

- Hook behavior unchanged: same validation, same triggers
- Python removal is internal implementation detail
- Output format, error handling, and trigger behavior identical

---

## Decisions and Rationale

### Why call scripts from Makefile?

**Decision**: Makefile targets invoke scripts; scripts are standalone.

**Rationale**: 
- Establishes single source of truth (script is canonical)
- Allows Windows users to call scripts directly
- Enables Unix users to continue using `make`
- Reduces duplication

### Why Git Bash over WSL2 for Windows?

**Decision**: Position Git Bash as primary Windows path, WSL2 as optional.

**Rationale**:
- Git Bash is included with Git for Windows (already installed by most developers)
- WSL2 requires additional setup and permission elevation
- Git Bash is POSIX-compatible and sufficient for this kit
- Reduces barrier to entry for beginners

### Why jq over python for JSON parsing?

**Decision**: Use jq with bash fallback for hook JSON parsing.

**Rationale**:
- Python not standard on Windows
- jq is single-purpose JSON tool (not intrusive)
- Bash-only fallback works on any system
- More reliable than sed-only parsing

### Why dual-path documentation?

**Decision**: Show `make` and scripts equally prominently in README.

**Rationale**:
- Neither path is "advanced" — both are entry points
- Existing users see familiar path; new Windows users see accessible path
- No gatekeeping or discouragement
- Signals that both are supported and equal

---

## Open Questions for Review

1. **Makefile refactoring scope**: Should we update other targets (`up`, `down`, `login`, `broken-branch`) to match the pattern of calling scripts, or keep them as-is?
   - Current state: `up`, `down`, `login`, `broken-branch` already call scripts. `validate` is the outlier.
   - Recommendation: Align `validate` with existing pattern.

2. **jq availability**: Should we require `jq` as a prerequisite, or rely on bash-only fallback?
   - Recommendation: `jq` is very lightweight; consider adding to PREREQUISITES. Provide bash fallback for resilience.

3. **README presentation**: Should quick-start paths be shown inline with OR, or in a table?
   - Recommendation: Use inline with OR for copy-paste friendliness, add a note about both paths.

4. **PREREQUISITES structure**: Create separate Windows/macOS/Linux sections, or keep flat structure?
   - Recommendation: Use clear section headers (## Windows: Git Bash (Primary), ## Windows: WSL2 (Optional), ## macOS, ## Linux) for scanability.

---

## Summary

This design provides a friction-free Windows Git Bash experience by:

1. Creating `scripts/validate.sh` as a standalone validation script that mirrors the Makefile target
2. Refactoring the Makefile `validate` target to call the script (consistent with other targets)
3. Restructuring README and PREREQUISITES to show dual paths and position Git Bash as primary
4. Removing the Python dependency from the validation hook using jq (or bash fallback)
5. Maintaining complete backward compatibility with existing Makefile workflow

All changes are additive, non-breaking, and maintain the principle of "single source of truth" (scripts are canonical, Makefile calls scripts, documentation shows both paths equally).
