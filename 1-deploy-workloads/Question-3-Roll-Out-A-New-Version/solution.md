# Solution — Question 3: Roll Out a New Version

Read this only after you tried the task yourself. The commands at the end matter least. What
matters is the thinking before them. When you finish reading, close this file and solve the
task again on your own.

---

## Step 1 — Turn the problem into a checklist

```bash
cd ~/lab-work/k8s-workloads-wl03
cat deployment.yaml
kubectl -n wl03 get deployment banking-api
grep -n version banking-api/src/banking_api/main.py
```

| Words in the problem | What it means for you |
|----------------------|-----------------------|
| version 1.1.0 | change `version="1.0.0"` in `main.py`, then build tag `1.1.0` |
| the old image stays | push a **new tag**. Never overwrite `1.0.0` |
| never fewer than 3 pods | `maxUnavailable: 0` |
| one extra pod at a time | `maxSurge: 1` |
| a new revision | Kubernetes counts every change to the pod template |

---

## Step 2 — Decide what must happen first

1. **Change** the code, then **test** it.
2. **Build** and **push** a new tag, `1.1.0`.
3. **Edit** `deployment.yaml`: the new image and the strategy.
4. **Apply** it, and **watch** the rollout.

Why a new tag and not `latest`? With a new tag, the manifest says exactly which code runs.
You can also go back to `1.0.0` in one command if 1.1.0 has a bug.

---

## Step 3 — Find the right page in the docs

- Updating a Deployment: <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#updating-a-deployment>
- Rolling update strategy: <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-update-deployment>
- Rolling back: <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-to-a-previous-revision>

---

## Step 4 — Use `--help` to pick only what you need

```bash
kubectl explain deployment.spec.strategy.rollingUpdate
kubectl rollout --help
```

| My need | Command or field |
|---------|------------------|
| Never go below 3 ready pods | `strategy.rollingUpdate.maxUnavailable: 0` |
| Start one extra pod at a time | `strategy.rollingUpdate.maxSurge: 1` |
| Watch the rollout | `kubectl rollout status` |
| See the revisions | `kubectl rollout history` |
| Go back one revision | `kubectl rollout undo` |

---

## Step 5 — Build it step by step

**1. Change the version, and test.**

```bash
cd banking-api
sed -i 's/version="1.0.0"/version="1.1.0"/' src/banking_api/main.py
poetry install
poetry run pytest
```

**2. Build and push the new tag.**

```bash
ACR=<your registry name>
docker build --platform linux/amd64 -t $ACR.azurecr.io/wl03/banking-api:1.1.0 .
az acr login --name $ACR
docker push $ACR.azurecr.io/wl03/banking-api:1.1.0
cd ..
```

**3. Edit `deployment.yaml`.** Change the tag in the `image:` line to `1.1.0`, and add the
strategy under `spec:`, next to `replicas:`:

```yaml
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0
      maxSurge: 1
```

**4. Apply, and watch.** In a second terminal, run `kubectl -n wl03 get pods -w` to see the
pods change one by one.

```bash
kubectl apply -f deployment.yaml
kubectl -n wl03 rollout status deployment/banking-api
```

---

## Step 6 — Check the result yourself

```bash
kubectl -n wl03 rollout history deployment/banking-api
kubectl -n wl03 get deployment banking-api -o wide
kubectl -n wl03 port-forward deployment/banking-api 8080:8000 &
curl http://localhost:8080/
kill %1
```

The history shows 2 revisions, and `GET /` shows `"version":"1.1.0"`.

**Try a rollback**, then roll forward again. Practice this now, when nothing is on fire:

```bash
kubectl -n wl03 rollout undo deployment/banking-api
kubectl -n wl03 rollout status deployment/banking-api
kubectl apply -f deployment.yaml
```

---

## Step 7 — When something goes wrong

| What you see | What it means | Fix |
|--------------|---------------|-----|
| the rollout waits forever | a new pod never becomes ready | `kubectl -n wl03 get pods`, then `describe` the new pod |
| `GET /` still says `1.0.0` | you pushed the old code with the new tag | change `main.py`, then build and push again |
| revision stays 1 | the pod template did not change | check the `image:` line in `deployment.yaml` |
| `deployment.yaml` still says `1.0.0` | you changed the cluster with `kubectl set image` only | change the file too, so the file and the cluster agree |

---

## Cheat sheet

| Goal | Command |
|------|---------|
| Watch a rollout | `kubectl -n <ns> rollout status deployment/<name>` |
| See revisions | `kubectl -n <ns> rollout history deployment/<name>` |
| Go back | `kubectl -n <ns> rollout undo deployment/<name>` |
| Watch pods change | `kubectl -n <ns> get pods -w` |

**What to remember:** every release gets a new tag. A rolling update with `maxUnavailable: 0`
replaces pods without losing capacity.

---

**Now close this file.** Run `./cleanup.bash` and `./setup.bash`, then solve the task again
on your own until `./validate.bash` passes.
