# Informe: despliegues progresivos con Argo Rollouts

## Objetivo

Implementar y observar despliegues progresivos en Kubernetes con las
estrategias Canary y Blue/Green. El laboratorio también incluye el demo oficial
de Argo Rollouts para visualizar el cambio de color de la aplicación.

## Entorno

- Kubernetes local en Docker Desktop, contexto `docker-desktop`.
- Controlador y plugin `kubectl-argo-rollouts` v1.11.0.
- Los manifiestos del taller se despliegan en el namespace `default`.
- El controlador de Argo Rollouts se instala en el namespace `argo-rollouts`.

## Recursos y estrategias

### Canary del taller: `argo-demo-canary`

El manifiesto [canary/rollout.yaml](canary/rollout.yaml) define cinco réplicas,
`maxSurge: 1`, `maxUnavailable: 0` y los pesos 20%, 40%, 60%, 80% y 100%.
Cada etapa intermedia contiene una pausa temporizada de cinco minutos y una
pausa manual. El contenedor usa las imágenes locales `argo-demo:v1` y
`argo-demo:v2`.

No se configura un router de tráfico externo para este recurso. Por eso los
pesos se aproximan mediante la cantidad de pods y no garantizan la misma
proporción exacta de solicitudes HTTP.

### Blue/Green del taller: `argo-demo-bluegreen`

El manifiesto [bluegreen/rollout.yaml](bluegreen/rollout.yaml) configura tres
réplicas y promoción manual. El servicio `argo-demo-active` apunta a la versión
activa; `argo-demo-preview` permite validar la candidata antes de promoverla.

### Demo oficial: `rollouts-demo`

Este es un ejemplo independiente de los dos recursos del taller. Usa la imagen
`argoproj/rollouts-demo` y una estrategia Canary. Su color se cambia actualizando
la imagen a `:blue` o `:green`.

## Validación observada

En la comprobación del 18 de diciembre de 2026:

| Recurso | Estrategia | Imagen / versión observada | Estado |
|---|---|---|---|
| `argo-demo-canary` | Canary | `argo-demo:v1` estable | Healthy, 5/5 pods disponibles |
| `argo-demo-bluegreen` | Blue/Green | `argo-demo:v1` activa | Healthy, 3/3 pods disponibles |
| `rollouts-demo` | Canary | `argoproj/rollouts-demo:blue` estable | Healthy, 5/5 pods disponibles, etapa 8/8 |

El dashboard mostró los tres Rollouts. El demo oficial respondió por el servicio
local y mostró la interfaz interactiva de Argo Rollouts.

## Comandos para reproducir

### Instalar el controlador y construir imágenes del taller

Desde la raíz del repositorio, con Docker Desktop y Kubernetes activos:

```powershell
kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml

docker build -t argo-demo:v1 .\app\v1
docker build -t argo-demo:v2 .\app\v2
```

### Ejecutar el Canary del taller

```powershell
kubectl apply -f .\canary\service.yaml
kubectl apply -f .\canary\rollout.yaml
kubectl argo rollouts get rollout argo-demo-canary --watch

kubectl argo rollouts set image argo-demo-canary nginx=argo-demo:v2
kubectl argo rollouts promote argo-demo-canary
```

El manifiesto pausa cinco minutos y luego requiere aprobación manual en cada
etapa intermedia. Si se desea continuar sin esperar la pausa temporizada, se
puede ejecutar `promote`; para aprobar una pausa manual, se ejecuta de nuevo.
Consultar el estado entre etapas con:

```powershell
kubectl argo rollouts get rollout argo-demo-canary
```

### Ejecutar el Blue/Green del taller

```powershell
kubectl apply -f .\bluegreen\active-service.yaml
kubectl apply -f .\bluegreen\preview-service.yaml
kubectl apply -f .\bluegreen\rollout.yaml

kubectl argo rollouts set image argo-demo-bluegreen nginx=argo-demo:v2
kubectl argo rollouts get rollout argo-demo-bluegreen --watch
kubectl argo rollouts promote argo-demo-bluegreen
```

### Cambiar el color del demo oficial

```powershell
kubectl argo rollouts set image rollouts-demo rollouts-demo=argoproj/rollouts-demo:blue
kubectl argo rollouts get rollout rollouts-demo --watch
```

Para regresar a la revisión anterior durante un despliegue:

```powershell
kubectl argo rollouts abort rollouts-demo
kubectl argo rollouts undo rollouts-demo
kubectl argo rollouts promote rollouts-demo --full
```

`rollouts-demo` y `argo-demo-canary` son recursos distintos; los comandos deben
usar el nombre del Rollout que se desea modificar.

### Dashboard y aplicaciones locales

En terminales separadas:

```powershell
kubectl argo rollouts dashboard --port 3100
kubectl port-forward service/rollouts-demo 8083:8080
kubectl port-forward service/argo-demo-canary 8080:80
kubectl port-forward service/argo-demo-preview 8081:80
kubectl port-forward service/argo-demo-active 8082:80
```

El dashboard y los port-forward solo son accesibles localmente mientras sus
comandos sigan ejecutándose:

- Dashboard: `http://127.0.0.1:3100/rollouts`
- Demo oficial: `http://127.0.0.1:8083`
- Canary del taller: `http://127.0.0.1:8080`
- Blue/Green preview: `http://127.0.0.1:8081`
- Blue/Green activo: `http://127.0.0.1:8082`

## Conclusión

El laboratorio permite comparar la promoción gradual de Canary con la
aprobación manual de Blue/Green. La validación observada dejó saludables los
dos recursos del taller en v1 y el demo oficial en azul. Los comandos de
promoción y rollback deben dirigirse al nombre correcto del recurso.
