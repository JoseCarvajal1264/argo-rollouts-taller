# Informe de evidencia

## Entorno ejecutado

- Contexto Kubernetes: `docker-desktop`
- Kubernetes: API activa en `https://kubernetes.docker.internal:6443`
- Argo Rollouts: controlador activo en `argo-rollouts`
- Plugin: `kubectl-argo-rollouts` v1.11.0

## Imágenes construidas

- `argo-demo:v1`: aplicación estable verde.
- `argo-demo:v2`: aplicación nueva azul.

Comprobación:

```text
REPOSITORY   TAG  IMAGE ID       SIZE
argo-demo    v2   25af8d6eb9ba   48.2MB
argo-demo    v1   3c1e282c8c04   48.2MB
```

## Canary ejecutado

Se configuraron estas etapas en `canary/rollout.yaml`:

```text
20% -> pausa manual
40% -> pausa manual
60% -> pausa manual
80% -> pausa manual
100%
```

El recurso fue aplicado y validado con:

```powershell
kubectl apply -f canary/rollout.yaml
kubectl argo rollouts set image argo-demo-canary nginx=argo-demo:v2
kubectl argo rollouts promote argo-demo-canary
kubectl argo rollouts abort argo-demo-canary
kubectl argo rollouts undo argo-demo-canary
```

Estado observado en la primera pausa manual:

```text
Status: Paused
Message: CanaryPauseStep
Step: 1/9
SetWeight: 20
ActualWeight: 20
Images: argo-demo:v1 (stable)
        argo-demo:v2 (canary)
```

Estado final después de las promociones manuales:

```text
Status: Healthy
Step: 9/9
SetWeight: 100
ActualWeight: 100
Images: argo-demo:v2 (stable)
```

Evidencia visual:

![Aplicación Canary v2](evidence/canary-v2.png)

## Blue/Green ejecutado

Estado observado antes de promover:

```text
Strategy: BlueGreen
Images: argo-demo:v1 (stable, active)
        argo-demo:v2 (preview)
Status: Paused
```

Promoción realizada:

```powershell
kubectl argo rollouts promote argo-demo-bluegreen
```

Estado después de la promoción:

```text
Images: argo-demo:v1
        argo-demo:v2 (stable, active)
Status: Healthy
```

Rollback ejecutado:

```powershell
kubectl argo rollouts undo argo-demo-bluegreen
kubectl argo rollouts promote argo-demo-bluegreen
```

Estado final:

```text
Images: argo-demo:v1 (stable, active)
        argo-demo:v2
Status: Healthy
```

Evidencia visual:

![Rollback Blue/Green a v1](evidence/bluegreen-v1-rollback.png)

## Capturas disponibles

- `evidence/canary-v2.png`: versión v2 publicada.
- `evidence/bluegreen-v1-rollback.png`: versión v1 activa después del rollback.
