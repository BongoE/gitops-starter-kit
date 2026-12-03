# Prerequisites

You need four things installed. Roughly 15 minutes on a fresh laptop.

| Tool | Why | Install |
|---|---|---|
| Docker Desktop (or Podman) | kind runs Kubernetes inside containers | https://docs.docker.com/get-docker/ |
| kind | Local Kubernetes cluster | https://kind.sigs.k8s.io/docs/user/quick-start/#installation |
| kubectl | Talk to the cluster | https://kubernetes.io/docs/tasks/tools/ |
| kustomize | Validate manifests locally (`make validate`) | https://kubectl.docs.kubernetes.io/installation/kustomize/ |

Optional: the `argocd` CLI (https://argo-cd.readthedocs.io/en/stable/cli_installation/) and `git` (you almost certainly have it).

## Windows: Git Bash (Recommended)

If you're on Windows, **Git Bash** (from [Git for Windows](https://gitforwindows.org/)) is your easiest path forward.

- Install Docker Desktop for Windows (it handles all the heavy lifting)
- Install [Git for Windows](https://gitforwindows.org/) — this includes Git Bash
- Install kind, kubectl, and kustomize into Git Bash
- Everything works out of the box with no extra configuration

This setup is fast, beginner-friendly, and requires no WSL2.

## Windows: WSL2 (Optional Alternative)

If you prefer WSL2, that works too — but it's not required. WSL2 adds extra complexity (dual filesystems, volume mounts, networking) that you don't need for this lab.

**Only choose WSL2 if:**
- You're already comfortable with Windows Subsystem for Linux
- You want a true Linux development environment
- Your team requires it

If you go this route, install Docker Desktop with WSL2 backend enabled, then install kind, kubectl, and kustomize inside your WSL2 distro.

## Hardware

Laptop: 4 GB RAM free is enough for the entire lab.

Check:
```bash
docker version && kind version && kubectl version --client && kustomize version
```
