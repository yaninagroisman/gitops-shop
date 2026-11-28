{{/*
Shared sync policy. Components depend on each other's CRDs (Strimzi ->
Kafka, cert-manager -> ClusterIssuer, Kyverno -> policies); instead of
ordering waves, every Application retries until its CRDs exist, and the
dry run skips kinds that are not installed yet.
*/}}
{{- define "apps.syncPolicy" -}}
syncPolicy:
  automated:
    prune: true
    selfHeal: true
  syncOptions:
    - CreateNamespace=true
    - ServerSideApply=true
    - SkipDryRunOnMissingResource=true
  retry:
    limit: 20
    backoff:
      duration: 30s
      factor: 2
      maxDuration: 5m
{{- end }}

{{- define "apps.metadata" -}}
metadata:
  name: {{ .name }}
  namespace: argocd
  finalizers:
    # Deleting the Application also deletes what it deployed.
    - resources-finalizer.argocd.argoproj.io
{{- end }}
