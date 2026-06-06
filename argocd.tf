# ArgoCD Namespace
resource "kubernetes_namespace" "argocd" {
  count = var.install_argocd ? 1 : 0

  metadata {
    name = var.argocd_namespace
    labels = {
      "pod-security.kubernetes.io/enforce" = "privileged"
    }
  }

  depends_on = [talos_machine_bootstrap.this]
}

# ArgoCD Helm Release
resource "helm_release" "argocd" {
  count = var.install_argocd ? 1 : 0

  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.argocd_chart_version
  namespace  = var.argocd_namespace

  values = [
    yamlencode({
      global = {
        domain = "argocd.local"
      }
      configs = {
        params = {
          "server.insecure" = true
        }
        secret = var.argocd_admin_password != "" ? {
          argocdServerAdminPassword = bcrypt(var.argocd_admin_password)
        } : {}
      }
      server = {
        service = {
          type = "ClusterIP"
        }
      }
      repoServer = {
        replicas = 1
      }
      applicationSet = {
        enabled = true
      }
    })
  ]

  depends_on = [kubernetes_namespace.argocd]
}

# App-of-Apps Application
resource "kubernetes_manifest" "app_of_apps" {
  count = var.install_argocd && var.app_of_apps_repo_url != "" ? 1 : 0

  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "app-of-apps"
      namespace = var.argocd_namespace
      finalizers = [
        "resources-finalizer.argocd.argoproj.io"
      ]
    }
    spec = {
      project = "default"
      source = {
        repoURL        = var.app_of_apps_repo_url
        targetRevision = var.app_of_apps_target_revision
        path           = var.app_of_apps_path
      }
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = var.argocd_namespace
      }
      syncPolicy = {
        automated = {
          prune      = true
          selfHeal   = true
          allowEmpty = false
        }
        syncOptions = [
          "CreateNamespace=true"
        ]
        retry = {
          limit = 5
          backoff = {
            duration    = "5s"
            factor      = 2
            maxDuration = "3m"
          }
        }
      }
    }
  }

  depends_on = [helm_release.argocd]
}
