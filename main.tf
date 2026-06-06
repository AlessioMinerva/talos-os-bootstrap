locals {
  cluster_endpoint = var.cluster_endpoint != "" ? var.cluster_endpoint : "https://${var.controlplane_ip}:6443"
}

# Generate machine secrets (tokens, certs, etc)
resource "talos_machine_secrets" "this" {
  talos_version = "v1.13"
}

# Generate control plane configuration
data "talos_machine_configuration" "controlplane" {
  cluster_name     = var.cluster_name
  cluster_endpoint = local.cluster_endpoint
  machine_type     = "controlplane"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  
  config_patches = [
    file(var.controlplane_patch_file)
  ]
}

# Generate worker configuration (if workers exist)
data "talos_machine_configuration" "worker" {
  count = length(var.worker_ips) > 0 ? 1 : 0
  
  cluster_name     = var.cluster_name
  cluster_endpoint = local.cluster_endpoint
  machine_type     = "worker"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  
  config_patches = [
    fileexists(var.worker_patch_file) ? file(var.worker_patch_file) : ""
  ]
}

# Apply configuration to control plane
resource "talos_machine_configuration_apply" "controlplane" {
  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.controlplane.machine_configuration
  node                        = var.controlplane_ip
  
  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/vda"
        }
      }
    })
  ]
}

# Apply configuration to workers
resource "talos_machine_configuration_apply" "worker" {
  count = length(var.worker_ips)
  
  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.worker[0].machine_configuration
  node                        = var.worker_ips[count.index]
  
  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/vda"
        }
      }
    })
  ]
}

# Bootstrap the cluster (only on control plane)
resource "talos_machine_bootstrap" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.controlplane_ip
  
  depends_on = [
    talos_machine_configuration_apply.controlplane,
    talos_machine_configuration_apply.worker
  ]
}

# Fetch kubeconfig after bootstrap
resource "talos_cluster_kubeconfig" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.controlplane_ip
  
  depends_on = [talos_machine_bootstrap.this]
}

# Save kubeconfig to file
resource "local_file" "kubeconfig" {
  content         = talos_cluster_kubeconfig.this.kubeconfig_raw
  filename        = "${path.module}/kubeconfig"
  file_permission = "0600"
}

# Save talosconfig to file
resource "local_sensitive_file" "talosconfig" {
  content = yamlencode({
    context = var.cluster_name
    contexts = {
      "${var.cluster_name}" = {
        endpoints = [var.controlplane_ip]
        nodes     = [var.controlplane_ip]
        ca  = talos_machine_secrets.this.client_configuration.ca_certificate
        crt = talos_machine_secrets.this.client_configuration.client_certificate
        key = talos_machine_secrets.this.client_configuration.client_key
      }
    }
  })
  filename        = "${path.module}/talosconfig"
  file_permission = "0600"
}
