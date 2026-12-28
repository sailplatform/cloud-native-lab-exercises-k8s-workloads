# Solution — Question 1: Deploy the Banking API

Read this only after you tried the task yourself. The commands at the end matter least. What
matters is the thinking before them. When you finish reading, close this file and solve the
task again on your own.

---

## Step 1 — Turn the problem into a checklist

First, look at what you were given:

```bash
cd ~/lab-work/k8s-workloads-wl01
ls banking-api
grep -n '____' banking-api/Dockerfile
```

| Words in the problem | What it means for you |
|----------------------|-----------------------|
| test it | `poetry install` and `poetry run pytest` in `banking-api/` |
| four blanks | fill every `____` in the Dockerfile |
| build an image | `docker build --platform linux/amd64 -t <registry>.azurecr.io/wl01/banking-api:1.0.0 .` |
| push it | `az acr login`, then `docker push` |
| run it on the cluster | a Deployment manifest in `deployment.yaml`, then `kubectl apply` |
| two pods, label, port | `replicas: 2`, `app: banking-api`, `containerPort: 8000` |

---

## Step 2 — Decide what must happen first

The order matters, because each step needs the one before it:

1. **Test** the code. A bug found now costs seconds. A bug found in the cluster costs minutes.
2. **Build** the image and **run it locally**. If it doesn't run on your jumpbox, it won't
   run on the cluster.
3. **Push** the image. The cluster can only pull images that are in a registry.
4. **Deploy** it with a manifest.
5. **Reach** it with `kubectl port-forward`.

---

## Step 3 — Find the right page in the docs

- The Deployment example: <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#creating-a-deployment>
- Multi-stage builds: <https://docs.docker.com/build/building/multi-stage/>
- Port forwarding: <https://kubernetes.io/docs/tasks/access-application-cluster/port-forward-access-application-cluster/>

The Deployment page has a complete manifest for nginx. Start from it. Change the names, the
image and the port. Don't write a manifest from memory.

---

## Step 4 — Use `--help` to pick only what you need

```bash
kubectl explain deployment.spec
kubectl explain deployment.spec.template.spec.containers.ports
kubectl port-forward --help
```

| My need | Command or field |
|---------|------------------|
| How many pods | `spec.replicas` |
| Which pods belong to the Deployment | `spec.selector.matchLabels` = `spec.template.metadata.labels` |
| Which port the app listens on | `containers[].ports[].containerPort` |
| Reach a pod from the jumpbox | `kubectl port-forward deployment/<name> <local>:<pod>` |

---

## Step 5 — Build it step by step

**1. Test the code.**

```bash
cd banking-api
poetry install
poetry run pytest
```

**2. Fill the blanks.** Read each TODO comment, then the lines around it:

| TODO | Answer | Why |
|------|--------|-----|
| 1 | `AS builder` | Stage 2 says `COPY --from=builder /app/src`, so the stage is named `builder`. |
| 2 | `--from=builder` | The venv was built in the `builder` stage. |
| 3 | `USER appuser` | The `useradd` line above creates `appuser`. |
| 4 | `EXPOSE 8000` | The `CMD` line starts the app with `--port 8000`. |

**3. Build the image, and run it locally.** Put your registry's name in a variable first.
`setup.bash` printed it.

> **On a Mac with Apple silicon?** Your computer's processor is ARM, but the AKS nodes use
> Intel/AMD (`amd64`). Always build with `--platform linux/amd64`, or the pods fail with
> `exec format error`. The jumpbox is already `amd64`, so the flag changes nothing there.

```bash
ACR=<your registry name>
IMAGE=$ACR.azurecr.io/wl01/banking-api:1.0.0
docker build --platform linux/amd64 -t $IMAGE .
docker run -d --rm --name bank-test -p 8000:8000 $IMAGE
curl http://localhost:8000/healthz
docker stop bank-test
```

**4. Push the image.** `az acr login` uses your Azure login to log Docker in to the registry:

```bash
az acr login --name $ACR
docker push $IMAGE
az acr repository show-tags --name $ACR --repository wl01/banking-api -o table
```

**5. Write the manifest.** Copy the example from the docs into `../deployment.yaml` and
change it. Put your registry's real name in the `image:` line:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: banking-api
  namespace: wl01
  labels:
    app: banking-api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: banking-api
  template:
    metadata:
      labels:
        app: banking-api
    spec:
      containers:
      - name: banking-api
        image: <your registry name>.azurecr.io/wl01/banking-api:1.0.0
        ports:
        - containerPort: 8000
```

**6. Apply it, and wait for the pods.**

```bash
cd ..
kubectl apply -f deployment.yaml
kubectl -n wl01 rollout status deployment/banking-api
```

---

## Step 6 — Check the result yourself

```bash
kubectl -n wl01 get deployment,pods -o wide
```

You see `2/2` ready, and two pods, maybe on different nodes. Now call the app.
`port-forward` connects a port on the jumpbox to a pod. It runs until you press `Ctrl+C`, so
start it in the background:

```bash
kubectl -n wl01 port-forward deployment/banking-api 8080:8000 &
curl http://localhost:8080/healthz
curl "http://localhost:8080/interest?principal=1000&rate=5&time=2"
kill %1
```

---

## Step 7 — When something goes wrong

| What you see | What it means | Fix |
|--------------|---------------|-----|
| `ErrImagePull` or `ImagePullBackOff` | the image name or tag is wrong, or it was never pushed | compare `kubectl -n wl01 describe pod` with `az acr repository show-tags` |
| `exec format error` in `kubectl logs` | the image was built for ARM | build again with `--platform linux/amd64` and push |
| `CrashLoopBackOff` | the app starts, then stops | read `kubectl -n wl01 logs deployment/banking-api` |
| `selector does not match template labels` | the two labels are different | use the same `app: banking-api` in both places |
| `unauthorized` on `docker push` | Docker is not logged in to the registry | `az acr login --name $ACR` |

---

## Cheat sheet

| Goal | Command |
|------|---------|
| Build for the cluster | `docker build --platform linux/amd64 -t <image> .` |
| Log in to the registry | `az acr login --name <registry>` |
| Push | `docker push <image>` |
| Deploy | `kubectl apply -f deployment.yaml` |
| Wait for it | `kubectl -n <ns> rollout status deployment/<name>` |
| See the pods | `kubectl -n <ns> get pods -o wide` |
| Reach it | `kubectl -n <ns> port-forward deployment/<name> 8080:8000` |

**What to remember:** test → build → run locally → push → deploy → check. You repeat these
six steps for every app in this lab.

---

**Now close this file.** Run `./cleanup.bash` and `./setup.bash`, then solve the task again
on your own until `./validate.bash` passes.
