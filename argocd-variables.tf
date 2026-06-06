variable "install_argocd" {
  description = "Whether to install ArgoCD"
  type        = bool
  default     = true
}

variable "argocd_namespace" {
  description = "Namespace for ArgoCD installation"
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "ArgoCD Helm chart version"
  type        = string
  default     = "7.7.11" # Latest stable as of template creation
}

variable "app_of_apps_repo_url" {
  description = "Git repository URL for app-of-apps pattern"
  type        = string
  default     = "" # Set this in terraform.tfvars
}

variable "app_of_apps_target_revision" {
  description = "Git branch/tag/commit for app-of-apps"
  type        = string
  default     = "main"
}

variable "app_of_apps_path" {
  description = "Path in repo where app definitions are located"
  type        = string
  default     = "apps"
}

variable "argocd_admin_password" {
  description = "ArgoCD admin password (leave empty for auto-generated)"
  type        = string
  default     = ""
  sensitive   = true
}
