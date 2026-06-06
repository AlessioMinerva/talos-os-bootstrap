output "talosconfig_path" {
  description = "Path to talos client configuration file"
  value       = local_sensitive_file.talosconfig.filename
}

output "kubeconfig" {
  description = "Kubernetes client configuration"
  value       = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive   = true
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint"
  value       = local.cluster_endpoint
}
