# Kubernetes Service routing with Kustomize

A Service can have no ready backends even when the application Pods are running. This lab uses two NGINX replicas and a ClusterIP Service to show how to check the route before deploying and how to investigate it after a sync.

## Architecture

```mermaid
flowchart TD
    A["Root Kustomization"] --> B["Deployment in demo-app"]
    A --> C["Service in demo-app"]
    B --> D["Two NGINX Pods"]
    C --> E["EndpointSlice controller"]
    D --> E
    E --> F["EndpointSlices with ready addresses"]
```

The [root Kustomization](kustomization.yaml) includes a [Namespace](namespace.yaml), [Deployment](deployment.yaml) and [Service](service.yaml). The separate [nested example](apps/nginx/) uses a different Deployment. Choose the repository root when reviewing the complete application. The manifests can be reconciled by Argo CD after an Application is configured in your environment.

## Verify locally

Use kubectl with Kustomize support, Bash, Python 3 and PyYAML. No cluster credentials are needed for the following commands.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install PyYAML==6.0.3
bash check-routing.sh
```

The [test](check-routing.sh) renders the root manifests, checks namespace, selectors and target ports, then introduces two errors in memory. Both errors must be rejected by the [validator](verify-selectors.py). No repository files or cluster objects are changed.

## Diagnose a running lab

After an approved deployment in a disposable cluster, compare the Pod labels, Service selector and ready addresses.

```bash
kubectl -n demo-app get pods -o wide --show-labels
kubectl -n demo-app get svc nginx-service -o yaml
kubectl -n demo-app get endpointslices -l kubernetes.io/service-name=nginx-service -o yaml
kubectl -n demo-app rollout status deployment/nginx-deployment --timeout=90s
```

If no Pods match, compare every selector key with the Pod template, including the labels added by Kustomize. If addresses exist but are not ready, inspect readiness and termination. If ready endpoints exist, check DNS, NetworkPolicies and the actual application listener. From a client Pod with curl in the same namespace, try `curl -fsS http://nginx-service/`.

## Scope and cleanup

The offline test cannot prove actual connectivity. The root configuration uses a legacy NGINX tag. Review and update the image before any real deployment. See [deployment notes](ROOT-DEPLOYMENT.md) and the [worked selector incident](https://github.com/Suffyan-Ali/Suffyan-Ali/blob/main/service-selector.md).

Offline validation requires no cluster cleanup. To undo a GitOps change, revert the relevant source commit and check reconciliation. Do not delete a shared namespace.

[Suffyan Ali](https://github.com/Suffyan-Ali) · [LinkedIn](https://www.linkedin.com/in/suffyanali)
