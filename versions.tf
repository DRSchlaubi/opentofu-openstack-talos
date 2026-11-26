terraform {
  required_providers {
    talos = {
      source  = "siderolabs/talos"
      version = "0.12.0"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = ">= 3"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.3.0"
    }
  }
}