resource "helm_release" "csi" {
  depends_on = [openstack_identity_application_credential_v3.this, helm_release.occm]
  chart      = "openstack-cinder-csi"
  repository = "https://kubernetes.github.io/cloud-provider-openstack"

  name      = "csi"
  namespace = "kube-system"

  values = [
    templatefile("${path.module}/files/csi.values.yaml.tftpl", {
      auth_url   = var.auth_url
      app_name   = openstack_identity_application_credential_v3.this.name
      app_id     = openstack_identity_application_credential_v3.this.id
      app_secret = openstack_identity_application_credential_v3.this.secret
      region     = openstack_identity_application_credential_v3.this.region
      project_id = openstack_identity_application_credential_v3.this.project_id
    })
  ]
}
