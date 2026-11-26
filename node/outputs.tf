resource "local_sensitive_file" "talosconfig" {
  depends_on = [data.talos_client_configuration.this]
  filename = "${path.root}/talosconfig"
  content  = data.talos_client_configuration.this.talos_config
}

resource "local_sensitive_file" "kubeconfig" {
  depends_on = [talos_cluster_kubeconfig.this]
  filename = "${path.root}/${lower(var.cluster_name)}-k8s.talos.yaml"
  content  = talos_cluster_kubeconfig.this.kubeconfig_raw
}

output "kubeconfig" {
  depends_on = [data.talos_cluster_health.this]
  value = talos_cluster_kubeconfig.this
  sensitive = true
}
