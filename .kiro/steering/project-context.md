---
inclusion: always
---

# gitops-starter-kit — Project Context

## What this project is

A self-contained GitOps learning lab built by Endah Bongo-Awah (Cloud Platform Engineer, AWS Community Builder, founder of Mentorship Matters Africa). It gives beginners a working local Kubernetes cluster + ArgoCD in one command, then walks them through six exercises that build real GitOps muscle memory.

Remote repository: https://github.com/BongoE/gitops-starter-kit.git
Default branch: `main`
Work happens on short-lived branches off main; improve/starter-kit-enhancements was merged in Oct 2026.

## Stack

- **Kubernetes**: kind (local single-node cluster named `gitops-starter`)
- **GitOps controller**: Argo CD (installed via raw manifest by default; Helm option added in `bootstrap/argocd-helm/`)
- **Manifest templating**: Kustomize (base + overlays pattern)
- **Sample app**: `ghcr.io/stefanprodan/podinfo:6.6.2` (tiny Go demo app)
- **CI**: GitHub Actions — `validate-manifests` workflow (kustomize build + kubeconform on every PR and push to main)
- **Shell**: bash scripts + Makefile for all developer workflows

## Directory structure

```
kind/                   — cluster definition (ports 30080 dev, 30081 prod)
argocd/                 — root-app.yaml: App of Apps bootstrap manifest
apps/                   — one ArgoCD Application CRD per environment
manifests/hello/        — sample app: base/ + overlays/dev + overlays/prod
exercises/              — six guided exercises (01-06, Markdown)
labs/broken-manifests/  — five deliberate bugs for exercise 04
labs/secrets/           — starter manifests for Sealed Secrets, ESO, SOPS+age
bootstrap/              — alternative ArgoCD installs (Helm chart added)
scripts/                — setup.sh, teardown.sh, argocd-login.sh, create-broken-branch.sh
docs/                   — DECISIONS.md (ADR log), GLOSSARY.md, PREREQUISITES.md, etc.
.github/workflows/      — validate.yaml + build-and-update.yaml (image CI reference)
.github/                — PULL_REQUEST_TEMPLATE.md
Makefile                — up, down, login, validate, broken-branch, help
LEARNING-PATH.md        — 8-week curriculum with teacher recommendations
```

## Key architecture decisions

1. **ArgoCD over Flux** — UI helps beginners see sync state. Manifests are tool-agnostic.
2. **Kustomize overlays over environment branches** — no merge hell; `diff overlays/dev overlays/prod` = full environment diff.
3. **Dev auto-syncs, prod requires manual sync** — deliberate: learners experience both models.
4. **App of Apps pattern** — one `kubectl apply -f argocd/root-app.yaml` rebuilds everything (disaster recovery in one line).
5. **No secrets in repo** — exercise 06 and `labs/secrets/` cover the patterns (Sealed Secrets, ESO, SOPS+age).

## Ports

| Port  | Environment | Notes |
|-------|-------------|-------|
| 8080  | ArgoCD UI   | `make login` port-forwards here |
| 30080 | hello-dev   | nodePort, mapped in kind/cluster.yaml |
| 30081 | hello-prod  | nodePort, mapped in kind/cluster.yaml |

## Environment differences (overlays)

| Setting        | dev                        | prod                              |
|----------------|----------------------------|-----------------------------------|
| Replicas       | 3                          | 2                                 |
| Namespace      | hello-dev                  | hello-prod                        |
| Sync policy    | Automated (prune+selfHeal) | Manual                            |
| nodePort       | 30080                      | 30081                             |
| UI color       | #34577c (blue, from base)  | #2f6b3a (green)                   |
| targetRevision | main (exercises 01-03), broken/troubleshooting-lab (exercise 04) | main |

## The five deliberate bugs (labs/broken-manifests/)

Used in exercise 04 (`broken/troubleshooting-lab` branch). Each teaches a different failure domain:

1. `../../bases` typo in kustomization.yaml → ArgoCD ComparisonError
2. Pod template label `app: helo` vs selector `app: hello` → Kubernetes API rejects Deployment
3. Image tag `6.6.2-latest` doesn't exist → ImagePullBackOff
4. Readiness probe at `/ready` instead of `/readyz` → pod Running but never Ready
5. Service `targetPort: 8080` instead of `9898` → ArgoCD green, app unreachable

## Improvements made in session (October 2026)

All changes are on branch `improve/starter-kit-enhancements` (PR open against main):

1. **`apps/hello-dev.yaml`** — `targetRevision` changed from `broken/troubleshooting-lab` to `main`; comment added explaining how to switch for exercise 04.
2. **`kind/cluster.yaml`** — added port mapping for 30081 (prod overlay).
3. **`.github/workflows/validate.yaml`** — added step to assert `labs/broken-manifests` still fails kustomize build (CI guard to prevent bugs being accidentally fixed).
4. **`.github/workflows/build-and-update.yaml`** — new file: reference workflow showing full CI/CD loop (build image → push GHCR → kustomize edit → open PR). Disabled by default until user adds Dockerfile/registry.
5. **`labs/secrets/`** — new folder: starter manifests for all three secrets patterns from exercise 06 (Sealed Secrets, External Secrets Operator, SOPS+age).
6. **`bootstrap/argocd-helm/`** — new folder: Helm-based ArgoCD install (`install.sh` + `values.yaml`). `bootstrap/README.md` updated to document both install paths.
7. **`.github/PULL_REQUEST_TEMPLATE.md`** — new file: guides first-time contributors with a checklist.
8. **`exercises/04-troubleshooting.md`** — expanded with explicit instructions to switch targetRevision before and after the lab.
9. **`exercises/05-promotion.md`** — updated: port 30081 now pre-mapped, no manual cluster edit needed.
10. **`exercises/06-secrets.md`** — updated to point learners at `labs/secrets/`.

## Makefile targets

```
make up             # kind cluster + ArgoCD + root Application
make down           # delete the cluster
make login          # print admin password + port-forward UI to localhost:8080
make validate       # kustomize build on both overlays (same check as CI)
make broken-branch  # create broken/troubleshooting-lab branch locally
make help           # self-documenting help
```

## Prerequisites (for running the kit)

docker, kind, kubectl, kustomize — see `docs/PREREQUISITES.md`

## Contribution notes

- PRs go to `main` via feature branches (never push directly to main)
- `make validate` must pass before opening a PR
- No plaintext secrets ever in the repo
- PR template is at `.github/PULL_REQUEST_TEMPLATE.md`
# Audience
Career transitioners with no cluster experience, many on Windows laptops with Git Bash. Explain like a mentor. Never assume make or python3 is installed.