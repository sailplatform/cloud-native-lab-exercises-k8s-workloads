# Practice Exercises — Running Workloads on Kubernetes

These are practice problems: **questions only**. There is no `setup.bash`, no
`validate.bash` and no `solution.md`. The worked questions taught you the skills. These
exercises help you practice until the steps feel natural.

Work on each one like an engineer works on a ticket:

1. **Turn the scenario into a checklist** of exact requirements.
2. **Test, build, run locally and push** before you deploy anything.
3. **Start from the docs' example manifest**, not from memory.
4. **Check the result yourself** with `kubectl get`, `describe`, `logs` and `port-forward`.

## Rules

- Use the lab cluster. Create a namespace for each exercise, for example
  `kubectl create namespace practice1`, and delete it when you finish.
- Push images to your lab registry, in a folder per exercise, for example
  `<acr>.azurecr.io/practice1/...`.
- Copy the source code you need from the worked questions' `starter/` folders.

---

## Exercise 1 — Scale up and down

Deploy the Banking API with 1 replica.

**Requirements**

- Scale it to 4 replicas with `kubectl scale`, and see on which nodes the pods run
- Change `replicas` in the manifest to 2 and apply it. Which number wins, and why?

---

## Exercise 2 — Environment variables

The sentiment API reads the model folder from `MODEL_DIR`.

**Requirements**

- Add an `env:` entry to the container that sets `HF_HUB_OFFLINE` to `"1"` (it is already
  set in the image; the manifest value wins)
- Show the value inside the pod with `kubectl exec ... -- printenv HF_HUB_OFFLINE`

---

## Exercise 3 — A liveness probe

A readiness probe stops traffic to a pod. A **liveness probe** restarts a container that
stops answering.

**Requirements**

- Add a liveness probe on `/healthz` to the Banking API
- Break it on purpose (a wrong path), and watch the `RESTARTS` column grow
- Fix it, and explain in one sentence when you would use each kind of probe

---

## Exercise 4 — Compare image sizes

**Requirements**

- Build the sentiment API once with the model baked in, and once without the
  `download_model.py` step
- Compare the sizes with `docker images`, and the pull times in `kubectl describe pod`
- Write two sentences: one benefit and one cost of baking the model into the image

---

## Exercise 5 — Roll back a bad release

**Requirements**

- Deploy Banking API `2.0.0`, where `GET /healthz` returns status code 500, with a readiness
  probe and `maxUnavailable: 0`
- Show that the old pods keep serving while the new pod never becomes ready
- Roll back with `kubectl rollout undo`, and check the history
