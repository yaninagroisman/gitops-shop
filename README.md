# gitops-shop

Desired state of the shop's Kubernetes environment on AKS, deployed by
Argo CD. The infrastructure (AKS, ACR, Key Vault, identities, Argo CD itself)
is Terraform in the application repository
([shop-azure-cicd](https://github.com/yaninagroisman/shop-azure-cicd)); this
repository holds only Kubernetes manifests.

**Status (2026-11-28):** written and checked statically (kustomize build,
kubeconform against Kubernetes 1.33 and the CRD schemas, `helm lint`). Not
yet synced to a running cluster: the first dev cluster had no free CPU for
the workloads (see the application repository, `docs/DECISIONS.md`,
"Capacity finding").

## Layout (AD-41)

| Path | Contents |
|---|---|
| `apps/` | Helm chart: one Argo CD Application per component (app of apps). Terraform's root Application points here |
| `platform/` | Our platform manifests (Kustomize): `gateway` (Gateway, Let's Encrypt issuers), `kafka` (Strimzi Kafka, topics), `mongodb`, `policies` (Kyverno image verification, NetworkPolicies) |
| `shop/` | The application (Kustomize): api, consumer, client. CI sets image tags with `kustomize edit set image` |

Third-party components (cert-manager, Strimzi, Kyverno) come straight from
their upstream Helm charts; versions are pinned in `apps/values.yaml`.

## Per-environment values (AD-45)

Registry and Key Vault names, workload identity client IDs, the Cosign
public key and the Gateway IP change every time the environment is
re-created. They are **not** committed: Terraform passes them to `apps/` as
Helm values on the root Application. `apps/values.yaml` lists the keys with
empty placeholders. None of them is secret.

## Ordering

Components depend on each other's CRDs. Every Application retries
(backoff up to 5 minutes) and skips the dry run for kinds that are not
installed yet, so the first sync converges on its own within a few minutes.

## Policies

Kyverno 1.20 runs only the CEL policy types (`policies.kyverno.io`); the
legacy `ClusterPolicy` kind is not executed any more and must not be used.

## How changes arrive

- **Image tags:** the application's CI pipeline runs `kustomize edit set
  image` in `shop/` and pushes to `main` with an SSH deploy key (AD-48,
  AD-49). Rollback = revert that commit.
- **Everything else:** a normal commit to `main`. Argo CD auto-syncs with
  prune and self-heal.

## After the first sync, verify

- every Application in `argocd` is Synced and Healthy;
- the Gateway Service uses the Terraform public IP; certificate `shop-tls` is Ready;
- labels assumed by the NetworkPolicies exist: `strimzi.io/broker-role` on
  the broker, `gateway.networking.k8s.io/gateway-name: shop` on the Gateway
  pod, `app: keda-operator` on KEDA;
- MongoDB starts as non-root and `rs.initiate()` succeeded (PostSync Job);
- an unsigned image in `shop` is denied by Kyverno.

## Local checks

```bash
helm template apps apps/ -f apps/ci-values.yaml   # renders the Applications
```
