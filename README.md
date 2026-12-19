# Argo Rollouts: Canary y Blue/Green

Laboratorio de despliegue progresivo en Kubernetes con Argo Rollouts. Ambos
recursos son `Rollout` (no `Deployment`) y parten de la version estable `v1`.

## Contenido

- `app/v1` y `app/v2`: paginas e imagenes de contenedor diferenciadas.
- `canary/`: estrategia Canary con pesos 20, 40, 60, 80 y 100.
- `bluegreen/`: estrategia Blue/Green con servicio activo, servicio preview y
  promocion manual.
- `evidence/`: capturas visuales de las aplicaciones.
- `EVIDENCIA.md`: informe, estado de validacion y lista de capturas pendientes.
- `INFORME-ARGO-ROLLOUTS.md`: informe del laboratorio, resultados observados y
  comandos para reproducir las estrategias y el demo oficial.

## Requisitos

- Docker Desktop con Kubernetes habilitado y en estado **Running**.
- `kubectl` y el plugin `kubectl-argo-rollouts`.

Comprueba el contexto y la conexion antes de empezar:

```powershell
kubectl config current-context
kubectl cluster-info
kubectl argo rollouts version
```

## Ver el estado de Argo Rollouts

En una terminal, iniciar el dashboard local:

```powershell
kubectl argo rollouts dashboard --port 3100
```

Abrir `http://127.0.0.1:3100/rollouts`. Los recursos de este laboratorio son
`argo-demo-canary` y `argo-demo-bluegreen`. Si tambien aparece `rollouts-demo`,
es el ejemplo independiente que ya estaba instalado en el cluster.

## Preparacion

Desde la raiz del repositorio:

```powershell
kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml

docker build -t argo-demo:v1 .\app\v1
docker build -t argo-demo:v2 .\app\v2
docker image ls argo-demo
```

El controlador se instala en el namespace `argo-rollouts`; los Rollouts y
servicios del laboratorio se crean en el namespace actual de `kubectl`.
`imagePullPolicy: Never` requiere que ambas imagenes esten disponibles en el
runtime del cluster local.

## Canary

Aplicar primero la version estable `v1` y el servicio:

```powershell
kubectl apply -f .\canary\service.yaml
kubectl apply -f .\canary\rollout.yaml
kubectl argo rollouts get rollout argo-demo-canary --watch
```

Cuando el Rollout este `Healthy` en v1, iniciar el cambio a v2:

```powershell
kubectl argo rollouts set image argo-demo-canary nginx=argo-demo:v2
kubectl argo rollouts get rollout argo-demo-canary --watch
```

El manifiesto define pesos 20, 40, 60, 80 y 100. En cada uno de los primeros
cuatro pesos se abre una pausa de cinco minutos para validar y luego una pausa
manual sin limite de tiempo. El despliegue no avanza de esa etapa hasta que se
promocione manualmente. Se puede esperar los cinco minutos o ejecutar
`promote` para terminar la pausa temporizada y, ya en la pausa manual, volver a
ejecutarlo para aprobar el siguiente escalon:

```powershell
kubectl argo rollouts get rollout argo-demo-canary
kubectl argo rollouts promote argo-demo-canary
```

Revisar el estado y la aplicacion en cada porcentaje antes de promover. Para
ver la pagina localmente, en otra terminal:

```powershell
kubectl port-forward service/argo-demo-canary 8080:80
```

Abrir `http://localhost:8080`. En este manifiesto no se configura un router de
trafico externo: los pesos Canary se implementan con replicas y, por tanto,
representan una proporcion aproximada de pods/endpoints, no una garantia de
porcentaje exacto de solicitudes.

### Simular un problema y volver a v1

En una pausa Canary, simular el fallo rechazando v2 durante la validacion (por
ejemplo, la respuesta de la pagina no cumple el criterio esperado). Abortar el
avance y restaurar la revision anterior; `abort` por si solo no sustituye al
rollback:

```powershell
kubectl argo rollouts abort argo-demo-canary
kubectl argo rollouts undo argo-demo-canary
kubectl argo rollouts promote argo-demo-canary --full
kubectl argo rollouts get rollout argo-demo-canary --watch
```

`--full` se usa aqui para completar de inmediato el rollback a la ultima
revision buena, sin detenerse en las pausas de Canary. Confirmar que el Rollout
vuelve a `Healthy` con `argo-demo:v1`.

## Blue/Green

Aplicar servicios y Rollout. La primera version activa es v1:

```powershell
kubectl apply -f .\bluegreen\active-service.yaml
kubectl apply -f .\bluegreen\preview-service.yaml
kubectl apply -f .\bluegreen\rollout.yaml
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

Crear la version candidata; v2 queda en preview hasta la aprobacion manual:

```powershell
kubectl argo rollouts set image argo-demo-bluegreen nginx=argo-demo:v2
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
kubectl port-forward service/argo-demo-preview 8081:80
```

Validar `http://localhost:8081` y promover cuando se apruebe:

```powershell
kubectl argo rollouts promote argo-demo-bluegreen
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

Si el problema se detecta despues de la promocion, volver a la revision previa y
promoverla: la promocion Blue/Green esta configurada como manual.

```powershell
kubectl argo rollouts undo argo-demo-bluegreen
kubectl argo rollouts status argo-demo-bluegreen --timeout 120s
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

Si el rollback queda pausado en preview, promover manualmente:

```powershell
kubectl argo rollouts promote argo-demo-bluegreen
```

## Capturas e informe

Consultar [EVIDENCIA.md](EVIDENCIA.md) para el estado de validacion, las
capturas tomadas durante la ejecucion y los resultados de la validacion.

## Limpiar

```powershell
kubectl delete -f .\canary\rollout.yaml
kubectl delete -f .\canary\service.yaml
kubectl delete -f .\bluegreen\rollout.yaml
kubectl delete -f .\bluegreen\active-service.yaml
kubectl delete -f .\bluegreen\preview-service.yaml
```
