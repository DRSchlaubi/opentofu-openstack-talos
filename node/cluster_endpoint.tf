# --- Load balancer (Octavia) ---
resource "openstack_lb_loadbalancer_v2" "cluster_enpoint" {
  name          = "kubernetes-apiserver"
  vip_subnet_id = var.lb_subnet
}

resource "openstack_lb_listener_v2" "listener" {
  name            = "kubernetes-apiserver"
  protocol        = "TCP"
  protocol_port   = 6443
  loadbalancer_id = openstack_lb_loadbalancer_v2.cluster_enpoint.id
}

resource "openstack_lb_pool_v2" "cluster_endpoint" {
  name        = "kubernetes-apiserver"
  protocol    = "TCP"
  lb_method   = "ROUND_ROBIN"
  listener_id = openstack_lb_listener_v2.listener.id
}

resource "openstack_lb_member_v2" "members" {
  count         = length(openstack_networking_floatingip_v2.talos-controlplanes)
  pool_id       = openstack_lb_pool_v2.cluster_endpoint.id
  address       = openstack_networking_floatingip_v2.talos-controlplanes[count.index].address
  protocol_port = 6443
  subnet_id     = var.lb_subnet
}

resource "openstack_lb_monitor_v2" "monitor" {
  pool_id     = openstack_lb_pool_v2.cluster_endpoint.id
  type        = "TCP"
  delay       = 5
  timeout     = 3
  max_retries = 3
}

resource "openstack_networking_floatingip_v2" "cluster_endpoint" {
  pool = var.floating_pool
  description = "${var.cluster_name}-kube-apiserver"
}

resource "openstack_networking_floatingip_associate_v2" "cluster_endpoint" {
  floating_ip = openstack_networking_floatingip_v2.cluster_endpoint.address
  port_id     = openstack_lb_loadbalancer_v2.cluster_enpoint.vip_port_id
}

output "lb_floating_ip" {
  value = openstack_networking_floatingip_v2.cluster_endpoint.address
}
