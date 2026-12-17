resource "openstack_networking_port_v2" "talos-controlplanes" {
  name               = "talos-controlplane-${count.index}"
  count              = var.controlplane_count
  network_id         = var.cluster_network
  admin_state_up     = true
  security_group_ids = [var.controlplane_secgroup]

  fixed_ip {
    subnet_id = var.controlplane_subnet
  }
}

resource "openstack_networking_floatingip_v2" "talos-controlplanes" {
  pool        = var.floating_pool
  description = "${var.cluster_name}-controlplane-${count.index}"
  count       = length(openstack_networking_port_v2.talos-controlplanes)
}

resource "openstack_networking_port_v2" "talos-workers" {
  name               = "talos-worker-${count.index}"
  count              = var.worker_count
  network_id         = var.cluster_network
  admin_state_up     = true
  security_group_ids = [var.worker_secgroup]

  fixed_ip {
    subnet_id = var.worker_subnet
  }
}

resource "openstack_networking_floatingip_v2" "talos-workers" {
  pool        = var.floating_pool
  description = "${var.cluster_name}-worker-${count.index}"
  count       = length(openstack_networking_port_v2.talos-workers)
}

resource "openstack_networking_floatingip_associate_v2" "talos-controlplanes" {
  count       = length(openstack_networking_port_v2.talos-controlplanes)
  floating_ip = openstack_networking_floatingip_v2.talos-controlplanes[count.index].address
  port_id     = openstack_networking_port_v2.talos-controlplanes[count.index].id
}

resource "openstack_networking_floatingip_associate_v2" "talos-workers" {
  count       = length(openstack_networking_port_v2.talos-workers)
  floating_ip = openstack_networking_floatingip_v2.talos-workers[count.index].address
  port_id     = openstack_networking_port_v2.talos-workers[count.index].id
}
