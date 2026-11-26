variable "cluster_name" {
  type = string
}

variable "auth_url" {
  type = string
  nullable = true
}

variable "lb_floating_network_id" {
  type = string
}

variable "lb_subnet_id" {
  type = string
}

variable "lb_network_id" {
  type = string
}
