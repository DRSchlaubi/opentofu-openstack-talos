resource "openstack_networking_secgroup_v2" "server" {
  name                 = "${var.name}-server"
  delete_default_rules = true
}

resource "openstack_networking_secgroup_v2" "agent" {
  name                 = "${var.name}-agent"
  delete_default_rules = true
}

resource "openstack_networking_secgroup_rule_v2" "server_outside4" {
  direction         = "egress"
  ethertype         = "IPv4"
  security_group_id = openstack_networking_secgroup_v2.server.id
}

resource "openstack_networking_secgroup_rule_v2" "server_outside6" {
  direction         = "egress"
  ethertype         = "IPv6"
  security_group_id = openstack_networking_secgroup_v2.server.id
}

resource "openstack_networking_secgroup_rule_v2" "agent_outside4" {
  direction         = "egress"
  ethertype         = "IPv4"
  security_group_id = openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "agent_outside6" {
  direction         = "egress"
  ethertype         = "IPv6"
  security_group_id = openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "outside_servers" {
  for_each = {
    for rule in concat(
      var.rules_apid_cidr != null ? [for r in var.rules_apid_cidr : { port : 50000, protocol : "tcp", source : r }] : [],
      var.rules_k8s_cidr != null ? [for r in var.rules_k8s_cidr : { port : 6443, protocol : "tcp", source : r }] : [],
    ) :
    format("%s-%s-%s", rule["source"], rule["protocol"], rule["port"]) => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = each.value.source
  security_group_id = openstack_networking_secgroup_v2.server.id
}

resource "openstack_networking_secgroup_rule_v2" "outside_agents" {
  for_each = {
    for rule in concat(
      var.rules_apid_cidr != null ? [for r in var.rules_apid_cidr : { port : 50000, protocol : "tcp", source : r }] : [],
    ) :
    format("%s-%s-%s", rule["source"], rule["protocol"], rule["port"]) => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = each.value.source
  security_group_id = openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "default" {
  for_each = {
    for rule in [
      # apid
      { port : 50000, protocol : "tcp", from : "server", to : "server" },
      { port : 50000, protocol : "tcp", from : "server", to : "agent" },
      # trustd
      { port : 50001, protocol : "tcp", from : "server", to : "server" },
      { port : 50001, protocol : "tcp", from : "agent", to : "server" },
      # kube-apiserver
      { port : 6443, protocol : "tcp", from : "server", to : "server" },
      { port : 6443, protocol : "tcp", from : "agent", to : "server" },
      # etcd
      { port : [2379, 2380], protocol : "tcp", from : "server", to : "server" },
      # kubelet API
      { port : 10250, protocol : "tcp", from : "server", to : "server" },
      { port : 10250, protocol : "tcp", from : "server", to : "agent" },
      { port : 10250, protocol : "tcp", from : "agent", to : "agent" },
      { port : 10250, protocol : "tcp", from : "agent", to : "server" },
      # Kube-scheduler
      { port : 10259, protocol : "tcp", from : "server", to : "server" },
      # kube-controller-manager
      { port : 10257, protocol : "tcp", from : "server", to : "server" },
      # kube-proxy
      { port : 10256, protocol : "tcp", from : "server", to : "server" },
      # Flannel vxlan
      { port : 4789, protocol : "udp", from : "server", to : "server" },
      { port : 4789, protocol : "udp", from : "server", to : "agent" },
      { port : 4789, protocol : "udp", from : "agent", to : "agent" },
      { port : 4789, protocol : "udp", from : "agent", to : "server" },
    ] :
    format("%s->%s-%s-%s", rule.from, rule.to, rule.protocol, try(join("-", rule.port), rule.port)) => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = try(tolist(each.value.port)[0], each.value.port)
  port_range_max    = try(tolist(each.value.port)[1], each.value.port)
  remote_ip_prefix  = each.value.from == "server" ? var.subnet_servers_cidr : var.subnet_agents_cidr
  security_group_id = each.value.to == "server" ? openstack_networking_secgroup_v2.server.id : openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "lb_agent_nodeport_range" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 30000
  port_range_max    = 32767
  remote_ip_prefix  = var.subnet_lb_cidr
  security_group_id = openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "server_server" {
  for_each = {
    for rule in var.rules_server_server :
    format("%s-%s%s", rule["protocol"], rule["port"], rule["name"] != null ? "-${rule["name"]}" : "") => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = var.subnet_servers_cidr
  security_group_id = openstack_networking_secgroup_v2.server.id
}

resource "openstack_networking_secgroup_rule_v2" "server_agent" {
  for_each = {
    for rule in var.rules_server_agent :
    format("%s-%s%s", rule["protocol"], rule["port"], rule["name"] != null ? "-${rule["name"]}" : "") => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = var.subnet_servers_cidr
  security_group_id = openstack_networking_secgroup_v2.agent.id
}

resource "openstack_networking_secgroup_rule_v2" "agent_server" {
  for_each = {
    for rule in var.rules_agent_server :
    format("%s-%s%s", rule["protocol"], rule["port"], rule["name"] != null ? "-${rule["name"]}" : "") => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = var.subnet_agents_cidr
  security_group_id = openstack_networking_secgroup_v2.server.id
}

resource "openstack_networking_secgroup_rule_v2" "agent_agent" {
  for_each = {
    for rule in var.rules_agent_agent :
    format("%s-%s%s", rule["protocol"], rule["port"], rule["name"] != null ? "-${rule["name"]}" : "") => rule
  }
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = var.subnet_agents_cidr
  security_group_id = openstack_networking_secgroup_v2.agent.id
}
