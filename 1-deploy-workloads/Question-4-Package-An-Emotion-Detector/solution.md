# Solution — Question 4: Package an Emotion Detector

Read this only after you tried the task yourself. The commands at the end matter least. What
matters is the thinking before them. When you finish reading, close this file and solve the
task again on your own.

---

## Step 1 — Turn the problem into a checklist

```bash
cd ~/lab-work/k8s-workloads-wl04/emotion-api
ls -a
cat README.md download_model.py
```

| Words in the problem | What it means for you |
|----------------------|-----------------------|
| no Dockerfile | write one. Question 2's Dockerfile is a good model to follow |
| multi-stage | a `builder` stage and a `runtime` stage |
| `.dockerignore` | keep `.venv/` and `model/` from your jumpbox out of the build |
| readiness probe | `readinessProbe.httpGet` on `/healthz`, port 8000 |
| normal user | `useradd` and `USER` in the Dockerfile |
| returns `joy` | the model's labels are lowercase: `joy`, `anger`, ... |

---

## Step 2 — Decide what must happen first

1. **Test** the app locally, with the model downloaded.
2. **Write** `.dockerignore` and the Dockerfile, then **build** and **run** locally.
3. **Push.**
4. **Write** the manifest with the probe, then **apply** it.

Compare `emotion-api` with `sentiment-api`. Only three things differ: the package name
(`emotion_api`), the model in `download_model.py`, and the labels it returns. So the
Dockerfile from Question 2 needs only one change: the path in `CMD`.

---

## Step 3 — Find the right page in the docs

- Probes: <https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/>
- `.dockerignore`: <https://docs.docker.com/build/concepts/context/#dockerignore-files>
- The model: <https://huggingface.co/j-hartmann/emotion-english-distilroberta-base>

---

## Step 4 — Use `--help` to pick only what you need

```bash
kubectl explain deployment.spec.template.spec.containers.readinessProbe
kubectl explain deployment.spec.template.spec.containers.readinessProbe.httpGet
```

| My need | Field |
|---------|-------|
| Which URL to check | `readinessProbe.httpGet.path: /healthz` |
| Which port | `readinessProbe.httpGet.port: 8000` |
| Wait before the first check | `initialDelaySeconds: 5` |
| How often to check | `periodSeconds: 5` |

---

## Step 5 — Build it step by step

**1. Test locally.**

```bash
poetry install
MODEL_DIR=model poetry run python download_model.py
MODEL_DIR=model poetry run pytest
```

**2. Write `.dockerignore`.** Without it, Docker sends your 300 MB `model/` folder and your
`.venv/` into the build:

```text
.venv/
model/
tests/
__pycache__/
.pytest_cache/
```

**3. Write the `Dockerfile`.**

```dockerfile
FROM python:3.15-slim AS builder
ARG POETRY_VERSION=2.4.1
ENV POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1 \
    PIP_NO_CACHE_DIR=1
RUN pip install "poetry==${POETRY_VERSION}"
WORKDIR /app
COPY pyproject.toml poetry.lock ./
RUN poetry install --only main --no-root
COPY README.md download_model.py ./
COPY src ./src
RUN poetry install --only main
RUN MODEL_DIR=/app/model .venv/bin/python download_model.py \
    && chmod -R a+rX /app/model

FROM python:3.15-slim AS runtime
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH" \
    MODEL_DIR=/app/model \
    HF_HUB_OFFLINE=1 \
    HF_HOME=/tmp/huggingface
WORKDIR /app
RUN useradd --system --no-create-home appuser
COPY --from=builder /app/.venv ./.venv
COPY --from=builder /app/src ./src
COPY --from=builder /app/model ./model
USER appuser
EXPOSE 8000
CMD ["fastapi", "run", "src/emotion_api/main.py", "--port", "8000"]
```

**4. Build, run locally, push.**

> **On a Mac with Apple silicon?** Your computer's processor is ARM, but the AKS nodes use
> Intel/AMD (`amd64`). Always build with `--platform linux/amd64`, or the pods fail with
> `exec format error`. The jumpbox is already `amd64`, so the flag changes nothing there.

```bash
ACR=<your registry name>
IMAGE=$ACR.azurecr.io/wl04/emotion-api:1.0.0
docker build --platform linux/amd64 -t $IMAGE .
docker run -d --rm --name emo-test -p 8000:8000 $IMAGE
sleep 15
curl -X POST http://localhost:8000/predict -H "Content-Type: application/json" -d '{"text": "I am so happy today!"}'
docker stop emo-test
az acr login --name $ACR
docker push $IMAGE
cd ..
```

**5. Write `deployment.yaml`.**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: emotion-api
  namespace: wl04
  labels:
    app: emotion-api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: emotion-api
  template:
    metadata:
      labels:
        app: emotion-api
    spec:
      containers:
      - name: emotion-api
        image: <your registry name>.azurecr.io/wl04/emotion-api:1.0.0
        ports:
        - containerPort: 8000
        resources:
          requests:
            cpu: 250m
            memory: 1Gi
          limits:
            memory: 2Gi
        readinessProbe:
          httpGet:
            path: /healthz
            port: 8000
          initialDelaySeconds: 5
          periodSeconds: 5
```

**6. Apply, and watch the `READY` column.** It stays `0/1` until the model has loaded:

```bash
kubectl apply -f deployment.yaml
kubectl -n wl04 get pods -w
```

---

## Step 6 — Check the result yourself

```bash
kubectl -n wl04 rollout status deployment/emotion-api
kubectl -n wl04 exec deploy/emotion-api -- id
kubectl -n wl04 port-forward deployment/emotion-api 8080:8000 &
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '{"text": "I am so happy today!"}'
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '{"text": "Why is this taking so long?! I hate waiting."}'
kill %1
```

`id` prints `appuser`, not `root`. This time, the first request works: Kubernetes waited for
the probe.

---

## Step 7 — When something goes wrong

| What you see | What it means | Fix |
|--------------|---------------|-----|
| `READY 0/1` for a long time | the probe fails | `kubectl -n wl04 describe pod` shows the probe's error; check the path and port |
| `ModuleNotFoundError: emotion_api` | the `CMD` path is wrong | `src/emotion_api/main.py` |
| the build is slow and huge | `.dockerignore` is missing | add it, with `.venv/` and `model/` |
| one pod is `Pending` | not enough free memory on the nodes | run `./cleanup.bash` in earlier questions |

---

## Cheat sheet

| Goal | Field or command |
|------|------------------|
| Ready only when healthy | `readinessProbe.httpGet.path` and `.port` |
| See probe failures | `kubectl -n <ns> describe pod <pod>` (Events) |
| See the user in a container | `kubectl -n <ns> exec deploy/<name> -- id` |
| Keep files out of a build | `.dockerignore` |

**What to remember:** a pod that is running is not always ready. A readiness probe tells
Kubernetes when the app can really answer.

---

**Now close this file.** Run `./cleanup.bash` and `./setup.bash`, then solve the task again
on your own until `./validate.bash` passes.
