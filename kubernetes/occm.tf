resource "helm_release" "occm" {
  depends_on = [openstack_identity_application_credential_v3.this]
  chart      = "openstack-cloud-controller-manager"
  repository = "https://kubernetes.github.io/cloud-provider-openstack/"

  name      = "occm"
  namespace = "kube-system"

  values = [
    templatefile("${path.module}/files/occm.values.yaml.tftpl", {
      auth_url   = var.auth_url
      app_name   = openstack_identity_application_credential_v3.this.name
      app_id     = openstack_identity_application_credential_v3.this.id
      app_secret = openstack_identity_application_credential_v3.this.secret
      region     = openstack_identity_application_credential_v3.this.region
      project_id = openstack_identity_application_credential_v3.this.project_id

      floating_network_id = var.lb_floating_network_id
      subnet_id           = var.lb_subnet_id
      network_id          = var.lb_network_id
      cluster_name        = var.cluster_name
    })
  ]
}
