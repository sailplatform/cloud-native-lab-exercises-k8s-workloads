# The lab cluster

Every question in this lab uses **one** AKS cluster and **one** container registry. The
Terraform files in this folder create them:

| File | What it holds |
|------|---------------|
| `main.tf` | resource group `lab-k8s-workloads-rg`, registry `acrwl<8 characters>`, cluster `aks-workloads` (2 nodes), and the AcrPull permission |
| `variables.tf` | the region (`centralus`) and the node size (`Standard_B2s_v2`) |
| `outputs.tf` | the registry's address, and the command that connects kubectl |

You wrote the same kind of files in Lab 1.

## Create the cluster (at the start of the lab)

```bash
cd cluster
terraform init
terraform apply
```

Type `yes` when Terraform asks. It takes about 5 minutes. Then connect kubectl to the cluster:

```bash
az aks get-credentials --resource-group lab-k8s-workloads-rg --name aks-workloads
kubectl get nodes
```

`kubectl get nodes` shows 2 `Ready` nodes. Now go back to the repo folder and start Question 1.

## Pause the cluster (at the end of a day)

A stopped cluster costs much less, and keeps everything you deployed:

```bash
az aks stop --resource-group lab-k8s-workloads-rg --name aks-workloads
az aks start --resource-group lab-k8s-workloads-rg --name aks-workloads
```

## Delete the cluster (at the end of the lab)

```bash
cd cluster
terraform destroy
```

This deletes the cluster, the registry and every image in it.
