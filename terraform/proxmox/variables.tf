variable "proxmox_username" {
  description = "Proxmox root username"
  type        = string
  sensitive   = true
}

variable "proxmox_password" {
  description = "Proxmox root password"
  type        = string
  sensitive   = true
}

variable "k3s_container_id" {
  description = "Container ID for K3s cluster"
  type        = number
  default     = 200
}

variable "k3s_memory" {
  description = "Memory allocation for K3s container in MB"
  type        = number
  # A cap, not a reservation
  default = 16384
}

variable "k3s_cores" {
  description = "CPU cores for K3s container"
  type        = number
  default     = 8
}

variable "k3s_swap" {
  description = "Swap allocation for K3s container in MB"
  type        = number
  default     = 2048
}

variable "k3s_root_disk_size" {
  description = "Root disk size for K3s container"
  type        = number
  default     = 128
}

variable "user_ssh_public_key" {
  description = "User SSH public key for root access"
  type        = string
  sensitive   = true
}

variable "tailscale_exit_node_container_id" {
  description = "Container ID for the Tailscale exit node (example LXC)"
  type        = number
  default     = 114
}

variable "tailscale_exit_node_memory" {
  description = "Memory allocation for Tailscale exit node container in MB"
  type        = number
  default     = 512
}

variable "tailscale_exit_node_cores" {
  description = "CPU cores for Tailscale exit node container"
  type        = number
  default     = 1
}

variable "tailscale_exit_node_swap" {
  description = "Swap allocation for Tailscale exit node container in MB"
  type        = number
  default     = 256
}

variable "tailscale_exit_node_root_disk_size" {
  description = "Root disk size for Tailscale exit node container"
  type        = number
  default     = 4
}

variable "agents_vm_id" {
  description = "VM ID of the agents VM"
  type        = number
  default     = 120
}

variable "agents_cores" {
  description = "vCPUs for the agents VM: agent sessions are mostly idle, waiting on the model"
  type        = number
  default     = 4
}

variable "agents_memory" {
  description = "Memory for the agents VM in MiB: a ceiling, with free page reporting returning what the guest frees"
  type        = number
  default     = 16384
}

variable "agents_disk_size" {
  description = "Disk for the agents VM in GiB: the OS, toolchains and session transcripts"
  type        = number
  default     = 80
}
