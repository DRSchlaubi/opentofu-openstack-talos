locals {
  kubeconfig = module.servers.kubeconfig
}

provider "helm" {
  kubernetes = {
    host                   = local.kubeconfig.kubernetes_client_configuration.host
    cluster_ca_certificate = base64decode(local.kubeconfig.kubernetes_client_configuration.ca_certificate)
    client_certificate     = base64decode(local.kubeconfig.kubernetes_client_configuration.client_certificate)
    client_key             = base64decode(local.kubeconfig.kubernetes_client_configuration.client_key)
  }
}

module "servers" {
  source        = "./node"
  cluster_name  = var.name
  talos_version = var.talos_version

  depends_on = [
    openstack_networking_router_interface_v2.agents,
    openstack_networking_router_interface_v2.lb,
    openstack_networking_router_interface_v2.servers,
    openstack_networking_secgroup_rule_v2.default,
    openstack_networking_secgroup_rule_v2.outside_servers
  ]

  cluster_network = openstack_networking_network_v2.net.id

  controlplane_secgroup = openstack_networking_secgroup_v2.server.id
  controlplane_subnet   = openstack_networking_subnet_v2.servers.id
  controlplane_count    = var.controlplane_count

  worker_secgroup = openstack_networking_secgroup_v2.agent.id
  worker_subnet   = openstack_networking_subnet_v2.agents.id
  worker_count    = var.worker_count

  floating_pool = var.floating_pool
  lb_subnet     = openstack_networking_subnet_v2.lb.id
  os_image_id   = var.os_image_id
}

module "kubernetes" {
  source     = "./kubernetes"
  depends_on = [module.servers.kubeconfig]

  auth_url               = var.auth_url
  cluster_name           = var.name
  lb_floating_network_id = data.openstack_networking_network_v2.floating_net.network_id
  lb_network_id          = openstack_networking_subnet_v2.lb.network_id
  lb_subnet_id           = openstack_networking_subnet_v2.lb.id
}
