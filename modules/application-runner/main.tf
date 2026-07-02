data "oci_core_images" "oracle_linux" {
  compartment_id   = var.compartment_id
  operating_system = "Oracle Linux"
  shape            = "VM.Standard.E4.Flex"
  sort_by          = "TIMECREATED"
  sort_order       = "DESC"
}

resource "terraform_data" "bootstrap_revision" {
  input = filesha256("${path.module}/templates/cloud-init.yaml.tftpl")
}

resource "oci_core_instance" "this" {
  availability_domain = var.availability_domain
  compartment_id      = var.compartment_id
  display_name        = "${var.project_name}-application-runner"
  shape               = "VM.Standard.E4.Flex"

  shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    nsg_ids          = var.nsg_ids
    assign_public_ip = var.assign_public_ip
  }

  metadata = {
    user_data = base64encode(templatefile("${path.module}/templates/cloud-init.yaml.tftpl", {
      cluster_id               = var.cluster_id
      region                   = var.region
      workload_service_account = var.workload_service_account
    }))
  }

  source_details {
    source_type = "image"
    source_id   = data.oci_core_images.oracle_linux.images[0].id
  }

  lifecycle {
    replace_triggered_by = [terraform_data.bootstrap_revision]
    precondition {
      condition     = !var.assign_public_ip
      error_message = "The private application runner must not receive a public IP."
    }
  }

  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}
