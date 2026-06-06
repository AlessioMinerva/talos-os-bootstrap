variable "cluster_name" {
  description = "Name of the Talos cluster"
  type        = string
  default     = "my-cluster"
}

variable "controlplane_ip" {
  description = "IP address of the control plane node"
  type        = string
}

variable "worker_ips" {
  description = "List of worker node IP addresses"
  type        = list(string)
  default     = []
}

variable "cluster_endpoint" {
  description = "Kubernetes API endpoint (defaults to controlplane IP)"
  type        = string
  default     = ""
}

variable "controlplane_patch_file" {
  description = "Path to control plane config patch file"
  type        = string
  default     = "../patch-cp.yaml"
}

variable "worker_patch_file" {
  description = "Path to worker config patch file"
  type        = string
  default     = "../patch-worker.yaml"
}
