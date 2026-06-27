resource "oci_core_instance" "langfuse" {
  availability_domain = var.availability_domain
  compartment_id      = var.compartment_id
  display_name        = "${var.project_name}-langfuse-compose"
  shape               = var.shape

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_in_gbs
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    nsg_ids          = var.nsg_ids
    assign_public_ip = var.assign_public_ip
  }

  metadata = {
    user_data = base64encode(templatefile("${path.module}/templates/cloud-init.yaml.tftpl", {
      project_name = var.project_name
    }))
  }

  source_details {
    source_type             = "image"
    source_id               = var.image_id
    boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
  }

  lifecycle {
    precondition {
      condition     = !var.assign_public_ip
      error_message = "assign_public_ip must remain false for the private Compute deployment."
    }
    precondition {
      condition     = var.subnet_id != null && trimspace(var.subnet_id) != ""
      error_message = "A private subnet is required. Set create_network=true or provide subnet_id."
    }
    precondition {
      condition     = var.nsg_ids != null && length(var.nsg_ids) > 0
      error_message = "At least one network security group is required. Set create_network=true or provide nsg_ids."
    }
  }

  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}
