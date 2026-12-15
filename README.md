# Argo Rollouts: Canary y Blue/Green

Proyecto de demostracion de despliegue progresivo en Kubernetes con Argo Rollouts.

## Contenido

- `app/v1`: version estable con fondo verde.
- `app/v2`: nueva version con fondo azul.
- `canary/`: Rollout Canary con pesos 20, 40, 60, 80 y 100.
- `bluegreen/`: Rollout Blue/Green con promocion manual.

La carpeta `cubos/` fue eliminada porque no pertenece a las estrategias solicitadas.

## Requisitos

- Docker Desktop con Kubernetes habilitado.
- `kubectl`.
- Plugin `kubectl-argo-rollouts`.

## Iniciar Docker Desktop y Kubernetes

1. Abrir Docker Desktop.
2. Entrar en **Settings > Kubernetes**.
3. Activar **Enable Kubernetes** y esperar el estado Running.

## Instalar Argo Rollouts

```powershell
kubectl create namespace argo-rollouts
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml
kubectl argo rollouts version
```

## Construir las dos versiones

```powershell
cd "C:\Users\JOSE LUIS\argo-rollouts-taller"

docker build -t argo-demo:v1 ./app/v1
docker build -t argo-demo:v2 ./app/v2
docker image ls argo-demo
```

## Despliegue Canary

```powershell
kubectl apply -f canary/service.yaml
kubectl apply -f canary/rollout.yaml
kubectl argo rollouts get rollout argo-demo-canary --watch

kubectl argo rollouts set image argo-demo-canary nginx=argo-demo:v2
```

El despliegue se detiene manualmente en 20, 40, 60 y 80 por ciento. Validar cada etapa y promover:

```powershell
kubectl argo rollouts get rollout argo-demo-canary
kubectl argo rollouts promote argo-demo-canary
```

Abrir el servicio en Docker Desktop o reenviar el puerto:

```powershell
kubectl port-forward service/argo-demo-canary 8080:80
```

Luego abrir `http://localhost:8080` y capturar la pantalla.

## Abortar y volver a la version estable

Si se detecta un problema:

```powershell
kubectl argo rollouts abort argo-demo-canary
kubectl argo rollouts get rollout argo-demo-canary
```

Tambien puede demostrarse el rollback con el historial:

```powershell
kubectl argo rollouts history argo-demo-canary
kubectl argo rollouts undo argo-demo-canary
kubectl argo rollouts get rollout argo-demo-canary --watch
```

## Despliegue Blue/Green

```powershell
kubectl apply -f bluegreen/active-service.yaml
kubectl apply -f bluegreen/preview-service.yaml
kubectl apply -f bluegreen/rollout.yaml

kubectl argo rollouts set image argo-demo-bluegreen nginx=argo-demo:v2
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

El trafico activo sigue en v1 mientras v2 queda disponible en el servicio preview. Validar v2:

```powershell
kubectl port-forward service/argo-demo-preview 8081:80
```

Abrir `http://localhost:8081`, confirmar v2 y promover:

```powershell
kubectl argo rollouts promote argo-demo-bluegreen
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

## Rollback Blue/Green

Si la version promovida falla:

```powershell
kubectl argo rollouts abort argo-demo-bluegreen
kubectl argo rollouts undo argo-demo-bluegreen
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
```

## Evidencia solicitada

Capturar, como minimo:

1. Estado inicial de la aplicacion v1.
2. Inicio del despliegue Canary.
3. Estado pausado al 20%.
4. Estado pausado al 40%.
5. Estado pausado al 60%.
6. Estado pausado al 80%.
7. Promocion manual a 100% y aplicacion v2.
8. Ejecucion de `abort` o `undo` y retorno a v1.
9. Version preview v2 en Blue/Green.
10. Promocion Blue/Green y rollback si se requiere.

## Limpiar recursos

```powershell
kubectl delete -f canary/service.yaml
kubectl delete -f canary/rollout.yaml
kubectl delete -f bluegreen/active-service.yaml
kubectl delete -f bluegreen/preview-service.yaml
kubectl delete -f bluegreen/rollout.yaml
```
