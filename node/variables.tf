variable "talos_version" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "controlplane_count" {
  default = 1
  type =  number
}

variable "cluster_network" {
  type = string
}

variable "controlplane_subnet" {
  type = string
}

variable "controlplane_secgroup" {
  type = string
}

variable "worker_count" {
  default = 1
  type = number
}

variable "worker_subnet" {
  type = string
}

variable "worker_secgroup" {
  type = string
}

variable "floating_pool" {
  type = string
}

variable "lb_subnet" {
  type = string
}

variable "os_image_id" {
  type = string
}

