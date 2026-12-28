# Solution — Question 5: Fix a Broken Deployment

Read this only after you tried the task yourself. The commands at the end matter least. What
matters is the thinking before them. When you finish reading, close this file and solve the
task again on your own.

---

## Step 1 — Turn the problem into a checklist

Start with what Kubernetes sees. Don't read the manifest first: look at the symptoms.

```bash
kubectl -n wl05 get deployment,pods
```

| Symptom | What it might mean |
|---------|--------------------|
| `ErrImagePull` / `ImagePullBackOff` | the image name or tag does not exist |
| `CrashLoopBackOff` / `OOMKilled` | the container starts, then dies |
| `Running` but `READY 0/1` | the readiness probe fails |

The problem says there are **three** mistakes. Keep a list, and fix one at a time.

---

## Step 2 — Decide what must happen first

Problems hide behind each other. The pod can't run out of memory before its image is
pulled, so you see the second problem only after you fix the first. Work in a loop:

1. **Look** (`get`, `describe`, `logs`).
2. **Fix** one thing in `deployment.yaml`.
3. **Apply**, and look again.

Always fix the **file**, not only the cluster. Then the file and the cluster agree, and the
next person who applies it does not bring the bug back.

---

## Step 3 — Find the right page in the docs

- Debugging pods: <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>
- Pod lifecycle and states: <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>

---

## Step 4 — Use `--help` to pick only what you need

| My need | Command |
|---------|---------|
| The state of each pod | `kubectl -n wl05 get pods` |
| Why a pod is in that state | `kubectl -n wl05 describe pod <pod>` (read **Events** at the bottom) |
| What the app printed | `kubectl -n wl05 logs <pod>` (add `--previous` after a crash) |
| What tags exist | `az acr repository show-tags --name $ACR --repository wl05/banking-api` |
| What the app's routes are | `grep -n '@app' banking-api/src/banking_api/main.py` |

---

## Step 5 — Build it step by step

**Mistake 1: the image tag.**

```bash
kubectl -n wl05 get pods
kubectl -n wl05 describe pod <one pod> | tail -n 15
ACR=<your registry name>
az acr repository show-tags --name $ACR --repository wl05/banking-api -o table
```

The Events say `manifest ... not found` for tag `1.0`. The registry only has `1.0.0`. In
`deployment.yaml`, change the image tag to `1.0.0`, then apply:

```bash
cd ~/lab-work/k8s-workloads-wl05
kubectl apply -f deployment.yaml
kubectl -n wl05 get pods -w
```

**Mistake 2: the memory limit.** The pods now start, then restart again and again:

```bash
kubectl -n wl05 describe pod <one pod> | grep -A 3 "Last State"
```

`Reason: OOMKilled`: the container used more memory than its limit. `16Mi` is far too small
for Python and FastAPI. Change the requests and limits:

```yaml
        resources:
          requests:
            cpu: 50m
            memory: 128Mi
          limits:
            memory: 256Mi
```

Apply again.

**Mistake 3: the readiness probe.** The pods now stay `Running`, but `READY` is `0/1`:

```bash
kubectl -n wl05 describe pod <one pod> | grep -i readiness
grep -n '@app' banking-api/src/banking_api/main.py
```

The probe calls `/health` and gets `404`. The app's route is `/healthz`. Fix the probe's
`path`, and apply again.

---

## Step 6 — Check the result yourself

```bash
kubectl -n wl05 rollout status deployment/banking-api
kubectl -n wl05 get deployment banking-api
kubectl -n wl05 port-forward deployment/banking-api 8080:8000 &
curl http://localhost:8080/healthz
kill %1
```

---

## Step 7 — When something goes wrong

| What you see | What it means | Fix |
|--------------|---------------|-----|
| old broken pods stay | the rollout waits for new pods to be ready | fix the next mistake; the old pods go away by themselves |
| `validate.bash` fails on the file | you fixed the cluster with `kubectl edit` only | make the same change in `deployment.yaml` |
| `OOMKilled` again | the limit is still too small | at least `128Mi` |

---

## Cheat sheet

| Pod state | First command | What to look for |
|-----------|---------------|------------------|
| `ImagePullBackOff` | `kubectl describe pod` | `not found` or `unauthorized` in Events |
| `CrashLoopBackOff` | `kubectl logs --previous` | the error the app printed |
| `OOMKilled` | `kubectl describe pod` | `Last State: Terminated, Reason: OOMKilled` |
| `Running`, `0/1` ready | `kubectl describe pod` | `Readiness probe failed` in Events |
| `Pending` | `kubectl describe pod` | `Insufficient cpu` or `memory` |

**What to remember:** read the pod's state, then its Events, then its logs. Fix one problem
at a time, in the file.

---

**Now close this file.** Run `./cleanup.bash` and `./setup.bash`, then solve the task again
on your own until `./validate.bash` passes.
