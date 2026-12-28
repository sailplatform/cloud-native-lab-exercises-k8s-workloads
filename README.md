# Running Workloads on Kubernetes

> **Topic:** Package FastAPI apps, including AI apps with a Hugging Face model, as container
> images, push them to Azure Container Registry, and run them on AKS with Deployments.
> Orchestrating Workloads on Kubernetes, Lab 2 of 5.

This lab is a safe place to practice. Each question is a short, realistic task. You get a
script that checks your work and a full solution that shows how an expert thinks. Nothing
here is graded. Make mistakes here, so you don't make them later in the graded project.

**Start with the lab primer in SAIL():** Running Workloads on Kubernetes (Lab Primer). It
explains the ideas behind these tasks.

**Offline and quick reference:**

- [`k8s-workloads-lab.pdf`](k8s-workloads-lab.pdf): the whole lab. Part 1 has the problems,
  Part 2 the solutions, and Part 3 the practice exercises.
- [`k8s-workloads-cheatsheet.pdf`](k8s-workloads-cheatsheet.pdf): the commands this lab uses,
  on one or two pages.

## Before you start

- The course **jumpbox** (Ubuntu 26.04 LTS), set up with the course's Lab Environment Setup
  primer: the **Azure CLI** (logged in), **Docker**, **Python 3.15** and **Poetry**.
- **Terraform** and **kubectl**, which you installed in Lab 1 (Provisioning Kubernetes
  Infrastructure with Terraform).
- This repo, cloned on the jumpbox:

  ```bash
  git clone https://github.com/sailplatform/cloud-native-lab-exercises-k8s-workloads.git
  cd cloud-native-lab-exercises-k8s-workloads
  ```

## Create the lab cluster first

All questions share **one** AKS cluster with 2 nodes and **one** container registry. The
Terraform files in [`cluster/`](cluster/) create them. Follow
[`cluster/README.md`](cluster/README.md):

```bash
cd cluster
terraform init
terraform apply
az aks get-credentials --resource-group lab-k8s-workloads-rg --name aks-workloads
kubectl get nodes
cd ..
```

> **The cluster costs money while it runs.** Stop it at the end of each day with
> `az aks stop`, and run `terraform destroy` in `cluster/` when you finish the lab. Both
> commands are in [`cluster/README.md`](cluster/README.md).

## How to work on a question

Every question has its own folder:

| File | What it is |
|------|------------|
| `setup.bash` | Checks your tools and the cluster, and prepares the starting state. |
| `problem.md` | The task and the exact requirements. |
| `validate.bash` | Checks your work and prints PASS or FAIL for each requirement. |
| `solution.md` | How an expert solves the task, step by step. |
| `cleanup.bash` | Deletes the question's namespace, its images and its work folder. |
| `starter/` | The app's source code, and sometimes a manifest. |

The learning loop:

1. Run `./setup.bash`, read `problem.md`, and **try to solve it yourself**.
2. Check with `./validate.bash`.
3. **Stuck?** Read `solution.md`.
4. **Then solve it on your own:** close the solution, run `./cleanup.bash` and `./setup.bash`,
   and do the task again until `./validate.bash` passes without help.
5. Run `./cleanup.bash`. The AI apps reserve a lot of memory, so clean up before the next
   question.

After the worked questions, do the **practice exercises** in the `practice/` folder. They have
no scripts and no solutions.

## Where your work goes

| What | Where | Example |
|------|-------|---------|
| Source code, Dockerfile, `deployment.yaml` | a work folder on the jumpbox | `~/lab-work/k8s-workloads-wl01` |
| Kubernetes objects | a namespace per question | `wl01` |
| Images | a folder per question in the lab registry | `acrwl<8 characters>.azurecr.io/wl01/banking-api:1.0.0` |

`setup.bash` prints all three. Shared settings are in [`lab-config.sh`](lab-config.sh).

## Questions

### [`1-deploy-workloads/`](1-deploy-workloads/) — Workloads

| # | Question | What you practice |
|---|----------|-------------------|
| 1 | [Deploy the Banking API](1-deploy-workloads/Question-1-Deploy-The-Banking-API/problem.md) | Test, build, push, deploy, port-forward; a Dockerfile with blanks |
| 2 | [Deploy a Sentiment Analysis API](1-deploy-workloads/Question-2-Deploy-A-Sentiment-Analysis-API/problem.md) | An AI model baked into the image; resource requests and limits |
| 3 | [Roll Out a New Version](1-deploy-workloads/Question-3-Roll-Out-A-New-Version/problem.md) | Image tags, rolling updates, rollout history and rollback |
| 4 | [Package an Emotion Detector](1-deploy-workloads/Question-4-Package-An-Emotion-Detector/problem.md) | Your own Dockerfile and manifest; readiness probes |
| 5 | [Fix a Broken Deployment](1-deploy-workloads/Question-5-Fix-A-Broken-Deployment/problem.md) | Troubleshooting with `get`, `describe`, `logs` and Events |

Plus [5 practice exercises](1-deploy-workloads/practice/exercises.md).

**Next lab:** Storing Data and Settings on Kubernetes. Later labs add Services
(networking) and security.
