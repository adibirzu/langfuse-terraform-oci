provider "oci" {
  region              = var.region
  config_file_profile = var.oci_config_profile != "" ? var.oci_config_profile : null
}

data "oci_containerengine_cluster_kube_config" "this" {
  cluster_id = module.oke.cluster_id

  depends_on = [module.oke]
}

locals {
  generated_kubeconfig   = yamldecode(data.oci_containerengine_cluster_kube_config.this.content)
  cluster_endpoint       = local.generated_kubeconfig["clusters"][0]["cluster"]["server"]
  cluster_ca_certificate = base64decode(local.generated_kubeconfig["clusters"][0]["cluster"]["certificate-authority-data"])
  cluster_id             = module.oke.cluster_id
  cluster_region         = var.region
}

provider "helm" {
  kubernetes = {
    host                   = local.cluster_endpoint
    cluster_ca_certificate = local.cluster_ca_certificate
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "oci"
      args        = ["ce", "cluster", "generate-token", "--cluster-id", local.cluster_id, "--region", local.cluster_region]
    }
  }
}

provider "kubernetes" {
  host                   = local.cluster_endpoint
  cluster_ca_certificate = local.cluster_ca_certificate
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "oci"
    args        = ["ce", "cluster", "generate-token", "--cluster-id", local.cluster_id, "--region", local.cluster_region]
  }
}
