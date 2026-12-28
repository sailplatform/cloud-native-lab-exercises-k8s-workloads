# Solution — Question 2: Deploy a Sentiment Analysis API

Read this only after you tried the task yourself. The commands at the end matter least. What
matters is the thinking before them. When you finish reading, close this file and solve the
task again on your own.

---

## Step 1 — Turn the problem into a checklist

```bash
cd ~/lab-work/k8s-workloads-wl02/sentiment-api
ls
cat download_model.py
grep -n '____' Dockerfile
```

| Words in the problem | What it means for you |
|----------------------|-----------------------|
| an AI model from Hugging Face | `download_model.py` saves it in the folder `MODEL_DIR` |
| baked into the image | the builder stage downloads it; the runtime stage copies it |
| four blanks | three are the model's folder, one is the path to `main.py` |
| requests and limits | `resources.requests` and `resources.limits` in the container |
| returns `POSITIVE` | call `POST /predict` and read `label` |

---

## Step 2 — Decide what must happen first

1. **Test** locally. The tests need the model, so download it into the project first.
2. **Fill** the blanks, **build**, and **run** the image locally.
3. **Push** it. The image is about 600 MB, so the first push takes a minute or two.
4. **Deploy** it with requests and limits.
5. **Wait** until the pod is ready, then call it.

---

## Step 3 — Find the right page in the docs

- Resources: <https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/>
- The model: <https://huggingface.co/distilbert/distilbert-base-uncased-finetuned-sst-2-english>

The resources page explains the difference:

- A **request** is what the scheduler **reserves** on a node for the pod.
- A **limit** is the most the container may use. A container that uses more memory than its
  limit is stopped (`OOMKilled`).

---

## Step 4 — Use `--help` to pick only what you need

```bash
kubectl explain deployment.spec.template.spec.containers.resources
kubectl describe nodes | grep -A 6 "Allocated resources"
```

| My need | Field |
|---------|-------|
| Reserve CPU | `resources.requests.cpu: 250m` (a quarter of one CPU) |
| Reserve memory | `resources.requests.memory: 1Gi` |
| Stop runaway memory | `resources.limits.memory: 2Gi` |

---

## Step 5 — Build it step by step

**1. Test locally.**

```bash
poetry install
MODEL_DIR=model poetry run python download_model.py
MODEL_DIR=model poetry run pytest
```

**2. Fill the blanks.**

| TODO | Answer | Why |
|------|--------|-----|
| 1 | `MODEL_DIR=/app/model` | `chmod -R a+rX /app/model` on the next line uses this folder. |
| 2 | `COPY --from=builder /app/model ./model` | Copy the folder the builder saved. `WORKDIR` is `/app`, so `./model` is `/app/model`. |
| 3 | `MODEL_DIR=/app/model` | The app reads `MODEL_DIR` to find the model at runtime. |
| 4 | `src/sentiment_api/main.py` | The code is copied to `/app/src`. |

**3. Build and run locally.** The model loads in a few seconds after the start:

> **On a Mac with Apple silicon?** Your computer's processor is ARM, but the AKS nodes use
> Intel/AMD (`amd64`). Always build with `--platform linux/amd64`, or the pods fail with
> `exec format error`. The jumpbox is already `amd64`, so the flag changes nothing there.

```bash
ACR=<your registry name>
IMAGE=$ACR.azurecr.io/wl02/sentiment-api:1.0.0
docker build --platform linux/amd64 -t $IMAGE .
docker run -d --rm --name senti-test -p 8000:8000 $IMAGE
sleep 15
curl -X POST http://localhost:8000/predict -H "Content-Type: application/json" -d '{"text": "I love this course"}'
docker stop senti-test
```

**4. Push.**

```bash
az acr login --name $ACR
docker push $IMAGE
```

**5. Write `../deployment.yaml`.** Start from the Question 1 manifest, and add `resources`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: sentiment-api
  namespace: wl02
  labels:
    app: sentiment-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: sentiment-api
  template:
    metadata:
      labels:
        app: sentiment-api
    spec:
      containers:
      - name: sentiment-api
        image: <your registry name>.azurecr.io/wl02/sentiment-api:1.0.0
        ports:
        - containerPort: 8000
        resources:
          requests:
            cpu: 250m
            memory: 1Gi
          limits:
            memory: 2Gi
```

**6. Apply it.** Pulling 600 MB takes a minute the first time:

```bash
cd ..
kubectl apply -f deployment.yaml
kubectl -n wl02 rollout status deployment/sentiment-api
```

---

## Step 6 — Check the result yourself

```bash
kubectl -n wl02 port-forward deployment/sentiment-api 8080:8000 &
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '{"text": "I love this course"}'
curl -X POST http://localhost:8080/predict -H "Content-Type: application/json" -d '{"text": "The wait was terrible"}'
kill %1
```

**Did you get `connection refused` right after the rollout?** Kubernetes said the pod was
ready, but the model was still loading. Without a **readiness probe**, Kubernetes thinks a
pod is ready as soon as its container starts. Wait a few seconds and try again. You fix this
properly in Question 4.

---

## Step 7 — When something goes wrong

| What you see | What it means | Fix |
|--------------|---------------|-----|
| the pod stays `Pending` | no node has 1Gi of free memory to reserve | `kubectl -n wl02 describe pod` shows `Insufficient memory`; delete pods from older questions |
| `OOMKilled` | the app used more memory than the limit | raise `limits.memory` |
| `PermissionError` or `FileNotFoundError` for the model | the model folder is missing or not readable | check TODO 1 and 2, and keep the `chmod` line |
| `connection refused` at first | the model is still loading | wait, or add a readiness probe (Question 4) |

---

## Cheat sheet

| Goal | Command or field |
|------|------------------|
| Reserve resources | `resources.requests.cpu` / `.memory` |
| Cap memory | `resources.limits.memory` |
| See why a pod is `Pending` | `kubectl -n <ns> describe pod <pod>` |
| See what a node has reserved | `kubectl describe nodes` (the "Allocated resources" part) |
| Call a POST endpoint | `curl -X POST <url> -H "Content-Type: application/json" -d '<json>'` |

**What to remember:** baking a model into the image makes the image big, but the pod needs
no internet. Always tell Kubernetes how much memory an AI app needs.

---

**Now close this file.** Run `./cleanup.bash` and `./setup.bash`, then solve the task again
on your own until `./validate.bash` passes.
