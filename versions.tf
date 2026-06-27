terraform {
  required_version = ">= 1.5.0"
  required_providers {
    oci        = { source = "oracle/oci", version = ">= 6.0.0" }
    helm       = { source = "hashicorp/helm", version = ">= 2.13.0" }
    kubernetes = { source = "hashicorp/kubernetes", version = ">= 2.29.0" }
    random     = { source = "hashicorp/random", version = ">= 3.6.0" }
    time       = { source = "hashicorp/time", version = ">= 0.12.0" }
  }
}
