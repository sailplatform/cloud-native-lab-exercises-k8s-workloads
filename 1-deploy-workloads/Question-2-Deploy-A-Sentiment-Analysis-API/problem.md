# Question 2 — Deploy a Sentiment Analysis API

## Scenario

The support team wants to know quickly if a customer message is happy or angry. A teammate
wrote `sentiment-api`, a FastAPI app with an AI model from Hugging Face. You send it text and
it answers `POSITIVE` or `NEGATIVE`. The model is **baked into the image**: the Dockerfile
downloads it while it builds. The image is bigger, but the pods start without internet
access. The Dockerfile has four blanks (`____`).

An AI model needs much more memory than the Banking API. Kubernetes must know this, so it
puts the pod on a node with enough free memory. You tell it with **resource requests and
limits**.

## Requirements

You are done when all of these are true:

| # | Requirement | Value |
|---|-------------|-------|
| 1 | The **Dockerfile** is complete | no `____` left in `sentiment-api/Dockerfile` |
| 2 | The **image** is in the lab registry | `<registry>.azurecr.io/wl02/sentiment-api:1.0.0` |
| 3 | Your **manifest** is saved | `deployment.yaml` in the work folder |
| 4 | A **Deployment** runs your image | name `sentiment-api`, namespace `wl02` |
| 5 | The container **requests** resources | CPU `250m`, memory `1Gi` |
| 6 | The container has a **memory limit** | `2Gi` |
| 7 | **One** pod runs and is ready | `replicas: 1` |
| 8 | The **model answers** | `POST /predict` with `{"text": "I love this course"}` returns `POSITIVE` |

> **Work folder:** `~/lab-work/k8s-workloads-wl02`. `setup.bash` prints it and your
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
