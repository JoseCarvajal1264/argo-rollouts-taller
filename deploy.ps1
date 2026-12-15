param(
    [ValidateSet("canary", "bluegreen")]
    [string]$Strategy = "canary",
    [ValidateSet("v1", "v2")]
    [string]$Version = "v2"
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot

kubectl cluster-info | Out-Host

kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml

& docker build -t "argo-demo:v1" (Join-Path $Root "app/v1")
& docker build -t "argo-demo:v2" (Join-Path $Root "app/v2")

if ($Strategy -eq "canary") {
    kubectl apply -f (Join-Path $Root "canary/service.yaml")
    kubectl apply -f (Join-Path $Root "canary/rollout.yaml")
    kubectl argo rollouts set image argo-demo-canary "nginx=argo-demo:$Version"
    kubectl argo rollouts get rollout argo-demo-canary --watch
}
else {
    kubectl apply -f (Join-Path $Root "bluegreen/active-service.yaml")
    kubectl apply -f (Join-Path $Root "bluegreen/preview-service.yaml")
    kubectl apply -f (Join-Path $Root "bluegreen/rollout.yaml")
    kubectl argo rollouts set image argo-demo-bluegreen "nginx=argo-demo:$Version"
    kubectl argo rollouts get rollout argo-demo-bluegreen --watch
}
