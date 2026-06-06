output "argocd_initial_password" {
  description = "ArgoCD initial admin password (retrieve from secret if not set)"
  value       = var.install_argocd ? (var.argocd_admin_password != "" ? "Custom password set" : "Run: kubectl -n ${var.argocd_namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d") : "ArgoCD not installed"
  sensitive   = true
}

output "argocd_server_url" {
  description = "ArgoCD server URL for port-forwarding"
  value       = var.install_argocd ? "kubectl port-forward svc/argocd-server -n ${var.argocd_namespace} 8080:443" : "ArgoCD not installed"
}

output "argocd_ui_url" {
  description = "ArgoCD UI URL after port-forward"
  value       = var.install_argocd ? "https://localhost:8080 (username: admin)" : "ArgoCD not installed"
}

output "app_of_apps_status" {
  description = "App-of-apps deployment status"
  value       = var.install_argocd && var.app_of_apps_repo_url != "" ? "App-of-apps deployed from ${var.app_of_apps_repo_url}" : var.install_argocd ? "App-of-apps not configured (set app_of_apps_repo_url)" : "ArgoCD not installed"
}
