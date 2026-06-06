# Talos OS Bootstrap with Terraform

Automates Talos Linux cluster bootstrap using the official Talos Terraform provider. This module handles cluster initialization, configuration application, and optional ArgoCD installation with GitOps app-of-apps pattern.

## Features

- 🚀 Automated Talos cluster bootstrap and configuration
- 🔐 Secure machine secrets and certificate generation
- 📦 Optional ArgoCD installation via Helm
- 🔄 GitOps-ready with app-of-apps pattern support
- 📝 Generates kubeconfig and talosconfig files automatically
- 🎯 Supports multi-node clusters (control plane + workers)

## Prerequisites

1. **VMs Created**: VMs already provisioned and running (via libvirt, Proxmox, or cloud provider)
2. **Talos Boot**: VMs booted into Talos maintenance mode (from ISO or PXE)
3. **Network Access**: VM IPs known and accessible from your machine
4. **Patch Files**: (Optional) Custom Talos configuration patches prepared

## Quick Start

### 1. Get VM IP Addresses

```bash
# For libvirt/KVM
virsh domifaddr talos-controlplane
virsh domifaddr talos-worker-1

# Or check your hypervisor's network management interface
```

### 2. Configure Your Cluster

```bash
# Copy example configuration
cp terraform.tfvars.example terraform.tfvars

# Edit with your actual values
vim terraform.tfvars
```

**Minimum required configuration:**
```hcl
cluster_name     = "my-cluster"
controlplane_ip  = "192.168.122.100"
worker_ips       = ["192.168.122.101"]
```

### 3. Initialize and Deploy

```bash
terraform init
terraform plan
terraform apply
```

**What happens during apply:**
1. ✅ Generates machine secrets (certificates, tokens)
2. ✅ Creates machine configurations for control plane and workers
3. ✅ Applies configurations to all nodes (installs Talos to `/dev/vda`)
4. ✅ Waits for nodes to reboot and become ready
5. ✅ Bootstraps the Kubernetes cluster
6. ✅ Generates `kubeconfig` and `talosconfig` files
7. ✅ (Optional) Installs ArgoCD and deploys app-of-apps

### 4. Access Your Cluster

```bash
# Use Kubernetes
export KUBECONFIG=$(pwd)/kubeconfig
kubectl get nodes
kubectl get pods -A

# Use Talos CLI
export TALOSCONFIG=$(pwd)/talosconfig
talosctl -n <CONTROLPLANE_IP> dashboard
talosctl -n <CONTROLPLANE_IP> get members
```

## Configuration Options

### Basic Cluster Settings

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `cluster_name` | Name of the Talos cluster | `"my-cluster"` | No |
| `controlplane_ip` | Control plane node IP address | - | **Yes** |
| `worker_ips` | List of worker node IPs | `[]` | No |
| `cluster_endpoint` | Kubernetes API endpoint | `https://<controlplane_ip>:6443` | No |
| `controlplane_patch_file` | Path to control plane config patch | `"../patch-cp.yaml"` | No |
| `worker_patch_file` | Path to worker config patch | `"../patch-worker.yaml"` | No |

### ArgoCD Settings

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `install_argocd` | Install ArgoCD on cluster | `true` | No |
| `argocd_namespace` | ArgoCD namespace | `"argocd"` | No |
| `argocd_chart_version` | ArgoCD Helm chart version | `"7.7.11"` | No |
| `argocd_admin_password` | Custom admin password | `""` (auto-generated) | No |
| `app_of_apps_repo_url` | Git repo for app-of-apps | `""` | No |
| `app_of_apps_target_revision` | Git branch/tag | `"main"` | No |
| `app_of_apps_path` | Path to app definitions | `"apps"` | No |

## Custom Configuration Patches

Create patch files to customize Talos configuration:

**Example `patch-cp.yaml` (control plane):**
```yaml
machine:
  network:
    interfaces:
      - interface: enp1s0
        dhcp: true
        routes:
          - network: 0.0.0.0/0
            gateway: 192.168.122.1
  kubelet:
    extraArgs:
      rotate-server-certificates: "true"
```

**Example `patch-worker.yaml` (workers):**
```yaml
machine:
  network:
    interfaces:
      - interface: enp1s0
        dhcp: true
        routes:
          - network: 0.0.0.0/0
            gateway: 192.168.122.1
  kubelet:
    extraArgs:
      rotate-server-certificates: "true"
```

> **Note**: The install disk (`/dev/vda`) is automatically added by this module. Don't include it in your patches.

## ArgoCD and GitOps

### Install ArgoCD

Set in your `terraform.tfvars`:
```hcl
install_argocd = true
```

### Configure App-of-Apps Pattern

```hcl
install_argocd = true
app_of_apps_repo_url = "https://github.com/your-username/your-gitops-repo.git"
app_of_apps_target_revision = "main"
app_of_apps_path = "apps"
```

### Access ArgoCD UI

```bash
# Get initial admin password (if not set in tfvars)
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d

# Port forward to access UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Open browser
open https://localhost:8080
# Username: admin
# Password: (from above command or your custom password)
```

## Outputs

After successful apply, Terraform provides:

- `talosconfig_path`: Path to Talos client configuration
- `kubeconfig`: Kubernetes client configuration (sensitive)
- `cluster_endpoint`: Kubernetes API endpoint
- `argocd_server_url`: Command to port-forward ArgoCD UI
- `argocd_ui_url`: ArgoCD UI access URL
- `app_of_apps_status`: App-of-apps deployment status

## Cleanup

## Cleanup

To destroy the cluster state (preserves VMs):
```bash
terraform destroy
```

> **⚠️ Important**: This only removes Terraform state and generated files. The Talos installation remains on the VMs. To fully reset:
>
> ```bash
> # Destroy Terraform resources
> terraform destroy
> 
> # Wipe the VMs (if using libvirt)
> virsh destroy talos-controlplane
> virsh undefine talos-controlplane --remove-all-storage
> ```

## Troubleshooting

### Cluster Bootstrap Fails

```bash
# Check node status
talosctl -n <IP> health
talosctl -n <IP> logs controller-runtime
talosctl -n <IP> services

# Rebootstrap if needed (DESTRUCTIVE)
talosctl -n <IP> reset --graceful=false --reboot
# Then re-run: terraform apply
```

### ArgoCD Not Accessible

```bash
# Check pod status
kubectl get pods -n argocd

# Check service
kubectl get svc -n argocd

# View logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server
```

### Can't Connect to Cluster

```bash
# Verify connectivity
ping <CONTROLPLANE_IP>

# Check Talos is responding
talosctl -n <CONTROLPLANE_IP> version

# Regenerate configs if needed
rm kubeconfig talosconfig
terraform apply -refresh=true
```

## Security Considerations

- 🔒 **Secrets Management**: The generated `terraform.tfstate` contains sensitive data. Keep it secure.
- 🔑 **Passwords**: Use strong passwords for `argocd_admin_password` or leave empty for auto-generated.
- 🔐 **GitOps Repos**: Use private repositories or properly configure RBAC for public repos.
- 📁 **Never commit**: `terraform.tfvars`, `kubeconfig`, `talosconfig`, or `*.tfstate` files to version control.

## Requirements

- Terraform >= 1.0
- Talos Linux v1.13+
- Network connectivity to VM IPs

## Providers

- [siderolabs/talos](https://registry.terraform.io/providers/siderolabs/talos/latest) ~> 0.7
- [hashicorp/helm](https://registry.terraform.io/providers/hashicorp/helm/latest) ~> 2.12
- [hashicorp/kubernetes](https://registry.terraform.io/providers/hashicorp/kubernetes/latest) ~> 2.25

## License

This project is provided as-is for bootstrapping Talos clusters.

## Contributing

Issues and pull requests welcome! Please ensure sensitive data is not included in any contributions.
