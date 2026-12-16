locals {
  auth_url         = "https://private-cloud.informatik.hs-fulda.de:5000/v3/"
  object_store_url = "https://s3.private-cloud.informatik.hs-fulda.de"
  region           = "RegionOne"

  talos_version = "1.14.8"

  worker_count       = 1
  controlplane_count = 1

  // Set this to null if a new image should be created
  os_image_id = "ae4c100a-aa2a-4275-b884-772cd4be009f" // Talos 1.14.8 imported on 16.12.2026
}

variable "project" {
  type = string
}

variable "username" {
  type = string
}

variable "password" {
  type = string
}

provider "openstack" {
  # change to ca_path
  tenant_name = var.project
  user_name   = var.username
  # checkov:skip=CKV_OPENSTACK_1
  password = var.password
  auth_url = local.auth_url
  region   = local.region

  # required as long as out keystone public endpoint still used a VIP as this
  # bypasses nginx reverse proxy and uses vault ca internal cert
  endpoint_overrides = {
    "identity" = local.auth_url
  }
}

module "talos" {
  source = "../.."

  floating_pool   = "ext_net"
  name            = var.project
  rules_apid_cidr = ["0.0.0.0/0"]
  rules_k8s_cidr  = ["0.0.0.0/0"]
  auth_url        = local.auth_url

  worker_count       = local.worker_count
  controlplane_count = local.controlplane_count

  os_image_id   = local.os_image_id
  talos_version = local.talos_version
}

terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = ">= 3.0.0"
    }
  }
}