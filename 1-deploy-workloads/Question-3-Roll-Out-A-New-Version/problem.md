# Question 3 — Roll Out a New Version

## Scenario

Version 1.0.0 of the Banking API runs on the cluster, with 3 pods. Customers use it all day.
The team made version **1.1.0**. You must replace the old pods with new ones **without any
moment when fewer than 3 pods serve requests**. Kubernetes does this with a **rolling
update**: it starts a new pod, waits until it is ready, then stops an old one, and repeats.

`setup.bash` builds version 1.0.0, pushes it and deploys it. It also copies the source code
and `deployment.yaml` into your work folder.

## Requirements

You are done when all of these are true:

| # | Requirement | Value |
|---|-------------|-------|
| 1 | The old **image** stays in the registry | `wl03/banking-api:1.0.0` |
| 2 | The new **image** is in the registry | `wl03/banking-api:1.1.0` (the app's `version` is `1.1.0`) |
| 3 | Your **manifest** has the new image | `deployment.yaml` in the work folder uses `1.1.0` |
| 4 | The **Deployment** runs the new image | `banking-api` in namespace `wl03` |
| 5 | The **rolling update** is safe | `maxUnavailable: 0`, `maxSurge: 1` |
| 6 | Kubernetes made a **new revision** | revision 2 or more |
| 7 | All **3 pods** are new and ready | 3 updated, 3 ready |
| 8 | The **new code** answers | `GET /` returns `"version":"1.1.0"` |

> **Work folder:** `~/lab-work/k8s-workloads-wl03`. `setup.bash` prints it and your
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
