variable "name" {
  type = string
}

variable "talos_version" {
  type    = string
  default = "1.14.7"
}

variable "floating_pool" {
  type = string
}

variable "rules_server_server" {
  type = list(object({
    port     = number
    protocol = string
    name     = optional(string)
  }))
  default = []
}

variable "rules_server_agent" {
  type = list(object({
    port     = number
    protocol = string
    name     = optional(string)
  }))
  default = []
}
variable "rules_agent_server" {
  type = list(object({
    port     = number
    protocol = string
    name     = optional(string)
  }))
  default = []
}

variable "rules_agent_agent" {
  type = list(object({
    port     = number
    protocol = string
    name     = optional(string)
  }))
  default = []
}

variable "rules_apid_cidr" {
  type        = list(string)
  description = "CIDR of IPs which cann access Talos apid"
  validation {
    condition     = var.rules_apid_cidr == null ? true : alltrue([for r in var.rules_apid_cidr : can(cidrnetmask(r))])
    error_message = "Must be a valid IPv4 CIDR list or null (no access)"
  }
}

variable "rules_k8s_cidr" {
  type        = list(string)
  description = "CIDR of IPs which cann access kubernetes-apiserver"
  validation {
    condition     = var.rules_k8s_cidr == null ? true : alltrue([for r in var.rules_k8s_cidr : can(cidrnetmask(r))])
    error_message = "Must be a valid IPv4 CIDR list or null (no access)"
  }
}

variable "subnet_servers_cidr" {
  type    = string
  default = "192.168.42.0/24"
}

variable "subnet_servers_vip" {
  type    = string
  default = null
}

variable "subnet_agents_cidr" {
  type    = string
  default = "192.168.43.0/24"
}

variable "subnet_lb_cidr" {
  type    = string
  default = "192.168.44.0/24"
}

variable "dns_nameservers4" {
  type = list(string)
  # Cloudflare
  default = ["1.1.1.1", "1.0.0.1"]
}

variable "auth_url" {
  type     = string
  nullable = true
}

variable "worker_count" {
  default = 1
  type    = number
}

variable "controlplane_count" {
  default = 1
  type    = number
}

variable "os_image_id" {
  type = string
  default = null
  description = "An OpenStack image ID for Talos, if unspecified a new one will be created from scratch"
}
