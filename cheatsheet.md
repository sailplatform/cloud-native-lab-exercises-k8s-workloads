---
title: "Running Workloads on Kubernetes — Cheat Sheet"
---

## The path of every app

| Step | Command |
|------|---------|
| 1. Test | `poetry install` then `poetry run pytest` |
| 2. Build for the cluster | `docker build --platform linux/amd64 -t <acr>.azurecr.io/<repo>:<tag> .` |
| 3. Run locally | `docker run -d --rm --name t -p 8000:8000 <image>` then `curl localhost:8000/healthz` |
| 4. Log in to the registry | `az acr login --name <acr>` |
| 5. Push | `docker push <image>` |
| 6. Deploy | `kubectl apply -f deployment.yaml` |
| 7. Wait | `kubectl -n <ns> rollout status deployment/<name>` |
| 8. Reach it | `kubectl -n <ns> port-forward deployment/<name> 8080:8000` |

## Deployment fields

| Goal | Field |
|------|-------|
| Number of pods | `spec.replicas` |
| Which pods it owns | `spec.selector.matchLabels` = `spec.template.metadata.labels` |
| The image | `containers[].image` |
| The app's port | `containers[].ports[].containerPort` |
| Reserve CPU and memory | `resources.requests.cpu` / `.memory` |
| Cap memory | `resources.limits.memory` |
| Ready only when healthy | `readinessProbe.httpGet.path` / `.port` |
| Safe rolling update | `strategy.rollingUpdate.maxUnavailable: 0`, `maxSurge: 1` |

## Look and troubleshoot

| Goal | Command |
|------|---------|
| Deployments and pods | `kubectl -n <ns> get deployment,pods -o wide` |
| Why a pod is stuck | `kubectl -n <ns> describe pod <pod>` (read Events) |
| What the app printed | `kubectl -n <ns> logs <pod>` (add `--previous` after a crash) |
| Run a command in a pod | `kubectl -n <ns> exec deploy/<name> -- <command>` |
| Explain a field | `kubectl explain deployment.spec.<field>` |
| Tags in the registry | `az acr repository show-tags --name <acr> --repository <repo>` |

## Rollouts

| Goal | Command |
|------|---------|
| Watch | `kubectl -n <ns> rollout status deployment/<name>` |
| History | `kubectl -n <ns> rollout history deployment/<name>` |
| Go back | `kubectl -n <ns> rollout undo deployment/<name>` |

## Pod states

| State | Usual cause |
|-------|-------------|
| `ImagePullBackOff` | wrong image name or tag, or not pushed |
| `CrashLoopBackOff` | the app starts, then exits; read the logs |
| `OOMKilled` | memory limit too low |
| `Running`, `0/1` ready | the readiness probe fails |
| `Pending` | no node has enough free CPU or memory |
| `exec format error` | the image was built for ARM; use `--platform linux/amd64` |

## Lab scripts and cluster

| Goal | Command |
|------|---------|
| Prepare / check / clean a question | `./setup.bash`, `./validate.bash`, `./cleanup.bash` |
| Pause / resume the cluster | `az aks stop` / `az aks start` `-g lab-k8s-workloads-rg -n aks-workloads` |
| Delete the cluster | `terraform destroy` in `cluster/` |
