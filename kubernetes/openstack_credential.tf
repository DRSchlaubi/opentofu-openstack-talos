resource "openstack_identity_application_credential_v3" "this" {
  name = "${var.cluster_name}-talos"
}
