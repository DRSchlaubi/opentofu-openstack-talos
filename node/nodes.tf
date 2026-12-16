locals {
  create_image = var.os_image_id == null ? 1 : 0
  image_id     = coalesce(var.os_image_id, one(openstack_images_image_v2.talos[*].id))
}
data "talos_image_factory_urls" "this" {
  count      = local.create_image
  schematic_id  = "376567988ad370138ad8b2698212367b8edcb69b5fd68c80be1f2ec7d603b4ba"
  talos_version = var.talos_version
  platform      = "openstack"
}

resource "openstack_images_image_v2" "talos" {
  count         = local.create_image
  container_format = "bare"
  image_source_url = data.talos_image_factory_urls.this[0].urls.disk_image
  disk_format      = "raw"
  decompress       = "true"
  name             = "Talos"

  lifecycle {
    // This is not how talos updates itself
    ignore_changes = all
  }
}

data "openstack_compute_flavor_v2" "m1-medium" {
  name = "m1.medium"
}
data "openstack_compute_flavor_v2" "m1-large" {
  name = "m1.large"
}

resource "openstack_compute_instance_v2" "talos-controlplanes" {
  depends_on = [openstack_networking_floatingip_v2.talos-controlplanes]
  name       = "talos-controlplane-${count.index}"
  image_id   = local.image_id
  flavor_id  = data.openstack_compute_flavor_v2.m1-medium.id
  count      = length(openstack_networking_port_v2.talos-controlplanes)

  network {
    port = openstack_networking_port_v2.talos-controlplanes[count.index].id
  }
}

resource "openstack_compute_instance_v2" "talos-workers" {
  depends_on = [openstack_networking_floatingip_v2.talos-workers]
  count      = length(openstack_networking_port_v2.talos-workers)
  name       = "talos-worker-${count.index}"
  image_id   = local.image_id
  flavor_id  = data.openstack_compute_flavor_v2.m1-large.id

  network {
    port = openstack_networking_port_v2.talos-workers[count.index].id
  }
}
