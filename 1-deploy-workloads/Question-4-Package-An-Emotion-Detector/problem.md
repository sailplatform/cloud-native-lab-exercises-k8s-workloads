# Question 4 — Package an Emotion Detector

## Scenario

The support team liked the sentiment API. Now they want more detail: is the customer
**angry, afraid, sad, surprised, disgusted, happy or neutral**? A teammate wrote
`emotion-api` with a Hugging Face model that detects 7 emotions. This time there is **no
Dockerfile and no manifest**. You write both.

In Question 2, you might have seen `connection refused` just after the pod started: the
model was still loading. This time, add a **readiness probe**. Kubernetes then sends
traffic to a pod only after `GET /healthz` answers.

`setup.bash` copies the source code into your work folder and creates the namespace `wl04`.

## Requirements

You are done when all of these are true:

| # | Requirement | Value |
|---|-------------|-------|
| 1 | A **multi-stage** Dockerfile | `emotion-api/Dockerfile` with two `FROM` lines |
| 2 | Local files stay out of the image | `emotion-api/.dockerignore` lists `.venv` and `model` |
| 3 | The **image** is in the lab registry | `<registry>.azurecr.io/wl04/emotion-api:1.0.0` |
| 4 | A **Deployment** runs your image | name `emotion-api`, namespace `wl04` |
| 5 | A **readiness probe** checks health | `httpGet` on path `/healthz`, port `8000` |
| 6 | The container **requests** resources | CPU `250m`, memory `1Gi` |
| 7 | **Two** pods run and are ready | `replicas: 2` |
| 8 | The app runs as a **normal user** | not root |
| 9 | The **model answers** | `POST /predict` with `{"text": "I am so happy today!"}` returns `joy` |

> **Work folder:** `~/lab-work/k8s-workloads-wl04`. `setup.bash` prints it and your
> registry's name.

## How to work on this question

1. Make sure the lab cluster is running (see [`cluster/README.md`](../../cluster/README.md)).
   Then go into this folder and prepare the question:

   ```bash
   ./setup.bash
   ```

2. **Try to solve it yourself.** Read the starting files first.
3. Check your work:

   ```bash
   ./validate.bash
   ```

4. **Stuck?** Read [`solution.md`](solution.md). It shows how an expert thinks through
   this task.
5. **Then do it on your own.** Close the solution, start again from a clean state, and
   solve the task without help until `./validate.bash` passes:

   ```bash
   ./cleanup.bash
   ./setup.bash
   ```

## Clean up

When you finish, delete this question's namespace, images and work folder. The lab cluster
stays for the next question:

```bash
./cleanup.bash
```
