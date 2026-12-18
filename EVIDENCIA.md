# Informe de evidencia: Argo Rollouts

## Entorno

- Kubernetes local: Docker Desktop, contexto `docker-desktop`, Kubernetes v1.32.2.
- Controlador y plugin Argo Rollouts: v1.11.0.
- Imágenes locales diferenciadas: `argo-demo:v1` y `argo-demo:v2`.
- Recursos del taller: `argo-demo-canary` y `argo-demo-bluegreen`, ambos de tipo
  `Rollout`.

El dashboard se abre con `kubectl argo rollouts dashboard --port 3100` en
`http://127.0.0.1:3100/rollouts`. El recurso `rollouts-demo`, si aparece en la
lista, es un ejemplo independiente que ya estaba en el clúster.

## Ejecución y validación

### Canary

Se estableció v1 como versión inicial y se cambió la imagen a v2. El Rollout se
detuvo en cada etapa configurada y se comprobó el peso real reportado por Argo:

| Etapa | Peso configurado | Peso reportado | Pods v2 listos | Disponibilidad |
|---|---:|---:|---:|---:|
| 1 | 20% | 20% | 1 de 5 | 5 de 5 |
| 2 | 40% | 40% | 2 de 5 | 5 de 5 |
| 3 | 60% | 60% | 3 de 5 | 5 de 5 |
| 4 | 80% | 80% | 4 de 5 | 5 de 5 |
| Final | 100% | 100% | 5 de 5 | 5 de 5 |

Cada etapa intermedia tiene una pausa de cinco minutos seguida de una pausa
manual indefinida. Se promovieron los pasos manualmente y el Rollout llegó a
`Healthy`, con v2 estable al 100%.

Para simular una validación fallida, se rechazó v2 durante la pausa del 20%. Se
ejecutaron `abort`, `undo` y `promote --full` para terminar el rollback sin
quedar detenido en las pausas de la estrategia. El estado final observado fue
`Healthy`, imagen estable `argo-demo:v1`, 5/5 réplicas disponibles.

El manifiesto no instala un router de tráfico HTTP. Por eso Argo reporta los
pesos pedidos y ajusta las réplicas; la proporción de solicitudes es aproximada
y puede variar por el balanceo de endpoints.

### Blue/Green

Se observó v1 en el servicio `active` y v2 en `preview`; ambos conjuntos
estuvieron listos antes de promover. La promoción manual movió el servicio
activo a v2 y el Rollout quedó `Healthy`. Después se ejecutó `undo`; el estado
final observado fue `Healthy`, con `argo-demo:v1` estable y activo.

## Capturas

Las imágenes de aplicación muestran la salida visual de v1 después del rollback
y v2 en el servicio preview de Blue/Green.

![Canary v1 después del rollback](evidence/canary-v1-rollback-runtime.png)

![Blue/Green v2 en preview](evidence/bluegreen-v2-preview-runtime.png)

También se conservan las capturas visuales previas de v2 Canary y del rollback
Blue/Green: `evidence/canary-v2.png` y `evidence/bluegreen-v1-rollback.png`.

## Reproducir

Los comandos de preparación, promoción manual, prueba de fallo y rollback
están en [README.md](README.md).
