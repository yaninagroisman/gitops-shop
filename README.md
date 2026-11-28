# gitops-shop

Desired state of the shop's Kubernetes environment on AKS, deployed by
Argo CD. The infrastructure (AKS, ACR, Key Vault, identities, Argo CD itself)
is Terraform in the application repository; this repository holds only
Kubernetes manifests.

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

## Local checks

```bash
helm template apps apps/ -f apps/ci-values.yaml   # renders the Applications
```
