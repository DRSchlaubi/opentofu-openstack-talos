terraform {
  required_providers {
    helm = {
      source = "hashicorp/helm"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
    }
  }
}
