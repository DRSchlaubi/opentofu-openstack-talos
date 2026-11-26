resource "talos_machine_secrets" "this" {}

locals {
  control-plane-floating-ips = [for i in range(length(openstack_networking_floatingip_v2.talos-controlplanes)) : openstack_networking_floatingip_v2.talos-controlplanes[i].address]
  control-plane-ips          = [for i in range(length(openstack_compute_instance_v2.talos-controlplanes)) : openstack_compute_instance_v2.talos-controlplanes[i].network[0].fixed_ip_v4]
  worker-floating-ips        = [for i in range(length(openstack_networking_floatingip_v2.talos-workers)) : openstack_networking_floatingip_v2.talos-workers[i].address]
  worker-ips                 = [for i in range(length(openstack_compute_instance_v2.talos-workers)) : openstack_compute_instance_v2.talos-workers[i].network[0].fixed_ip_v4]
  cluster-address            = openstack_networking_floatingip_v2.cluster_endpoint.address
  cluster-endpont            = "https://${local.cluster-address}:6443"
}

data "talos_machine_configuration" "controlplanes" {
  count            = length(openstack_compute_instance_v2.talos-controlplanes)
  cluster_endpoint = local.cluster-endpont
  cluster_name     = var.cluster_name
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  machine_type     = "controlplane"
  config_patches = [
    file("${path.module}/talos-patches/enable-cloud-provider.yaml"),
    yamlencode({
      machine = {
        certSANs = [
          local.control-plane-floating-ips[count.index],
          local.control-plane-ips[count.index]
        ]
      }
    }),
    templatefile("${path.module}/talos-patches/cluster-ips.yaml.tftpl", {
      cluster-address = local.cluster-address
      control-plane-floating-ip = local.control-plane-floating-ips[count.index]
      control-plane-ip = local.control-plane-ips[count.index]
    })
  ]
}

data "talos_machine_configuration" "workers" {
  count            = length(openstack_compute_instance_v2.talos-workers)
  cluster_endpoint = local.cluster-endpont
  cluster_name     = var.cluster_name
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  machine_type     = "worker"

  config_patches = [file("${path.module}/talos-patches/enable-cloud-provider.yaml")]
}

data "talos_client_configuration" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  cluster_name         = var.cluster_name
  endpoints = local.control-plane-floating-ips
  nodes = concat(local.control-plane-floating-ips, local.worker-floating-ips)
}

resource "talos_machine_configuration_apply" "control-planes" {
  count      = length(openstack_compute_instance_v2.talos-controlplanes)
  depends_on = [openstack_compute_instance_v2.talos-controlplanes, openstack_networking_floatingip_associate_v2.talos-workers]

  client_configuration        = talos_machine_secrets.this.client_configuration
  node                        = local.control-plane-ips[count.index]
  machine_configuration_input = data.talos_machine_configuration.controlplanes[count.index].machine_configuration
  endpoint                    = local.control-plane-floating-ips[count.index]
}

resource "talos_machine_configuration_apply" "workers" {
  count      = length(openstack_compute_instance_v2.talos-workers)
  depends_on = [talos_machine_configuration_apply.control-planes, openstack_compute_instance_v2.talos-workers, openstack_networking_floatingip_associate_v2.talos-workers]

  client_configuration        = talos_machine_secrets.this.client_configuration
  node                        = local.worker-ips[count.index]
  machine_configuration_input = data.talos_machine_configuration.workers[count.index].machine_configuration
  endpoint                    = local.worker-floating-ips[count.index]
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [talos_machine_configuration_apply.control-planes]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = openstack_networking_floatingip_v2.talos-controlplanes[0].address
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on           = [talos_machine_bootstrap.this]
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = openstack_networking_floatingip_v2.talos-controlplanes[0].address
}

data "talos_cluster_health" "this" {
  depends_on           = [talos_machine_bootstrap.this, talos_machine_configuration_apply.workers, openstack_networking_floatingip_associate_v2.cluster_endpoint]
  client_configuration = data.talos_client_configuration.this.client_configuration
  control_plane_nodes  = local.control-plane-ips
  worker_nodes         = local.worker-ips
  endpoints            = [local.control-plane-floating-ips[0]]
}
