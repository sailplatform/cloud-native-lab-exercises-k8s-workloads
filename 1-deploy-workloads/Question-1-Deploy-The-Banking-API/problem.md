# Question 1 — Deploy the Banking API

## Scenario

The Banking API from the Software Development labs is ready for its first real users. It
must now run on the team's Kubernetes cluster. That means one trip through the whole path:
**test it, build an image, push the image to the registry, and run it on the cluster.** The
Dockerfile is almost done, but a teammate left four blanks (`____`) in it.

`setup.bash` copies the app's source code into your work folder and creates the namespace
`wl01`. A **namespace** is a named part of the cluster. Everything for this question goes
in it.

## Requirements

You are done when all of these are true:

| # | Requirement | Value |
|---|-------------|-------|
| 1 | The **Dockerfile** is complete | no `____` left in `banking-api/Dockerfile` |
| 2 | The **image** is in the lab registry | `<registry>.azurecr.io/wl01/banking-api:1.0.0` |
| 3 | Your **manifest** is saved | `deployment.yaml` in the work folder |
| 4 | A **Deployment** runs in the namespace | name `banking-api`, namespace `wl01` |
| 5 | It runs **your image** | the image from requirement 2 |
| 6 | Its pods have a **label** | `app=banking-api` |
| 7 | The container **port** is set | `containerPort: 8000` |
| 8 | **Two** pods run and are ready | `replicas: 2` |
| 9 | The **app answers** | `GET /healthz` returns `{"status":"ok"}` |

> **Work folder:** `~/lab-work/k8s-workloads-wl01`. `setup.bash` prints it and your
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
