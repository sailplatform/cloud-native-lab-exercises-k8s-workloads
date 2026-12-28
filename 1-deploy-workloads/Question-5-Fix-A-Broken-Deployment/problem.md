# Question 5 — Fix a Broken Deployment

## Scenario

A teammate deployed the Banking API to the namespace `wl05` on a Friday evening, then left.
Nothing works. **The image is fine and in the registry. The manifest has three mistakes.**
Your job is to find them with `kubectl`, fix `deployment.yaml`, and apply it again.

Don't guess. Kubernetes tells you what is wrong, if you know where to look:
`kubectl get`, `kubectl describe`, `kubectl logs` and the Events.

`setup.bash` pushes the image, then applies the broken `deployment.yaml` from your work
folder.

## Requirements

You are done when all of these are true:

| # | Requirement | Value |
|---|-------------|-------|
| 1 | The fixes are in your **manifest file** | `deployment.yaml` in the work folder uses tag `1.0.0` and `/healthz` |
| 2 | The **image** exists | `<registry>.azurecr.io/wl05/banking-api:1.0.0` |
| 3 | The app has **enough memory** | memory limit at least `128Mi` |
| 4 | The **readiness probe** checks the right URL | `/healthz` on port `8000` |
| 5 | **Two** pods run and are ready | `2/2` |
| 6 | The Deployment is **Available** | condition `Available` = `True` |
| 7 | The **app answers** | `GET /healthz` returns `{"status":"ok"}` |

> **Work folder:** `~/lab-work/k8s-workloads-wl05`. `setup.bash` prints it and your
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
