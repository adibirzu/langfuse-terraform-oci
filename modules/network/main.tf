resource "oci_core_vcn" "this" {
  count          = var.create_network ? 1 : 0
  compartment_id = var.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "${var.project_name}-vcn"
  dns_label      = substr(replace(var.project_name, "-", ""), 0, 15)
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}

resource "oci_core_nat_gateway" "this" {
  count          = var.create_network ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-nat"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}

resource "oci_core_internet_gateway" "public_edge" {
  count          = var.create_network && var.public_ingress_enabled ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-public-edge-igw"
  enabled        = true
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}

resource "oci_core_route_table" "private" {
  count          = var.create_network ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-private-rt"
  route_rules {
    network_entity_id = oci_core_nat_gateway.this[0].id
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_route_table" "edge" {
  count          = var.create_network && var.public_ingress_enabled ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-edge-rt"
  route_rules {
    network_entity_id = oci_core_internet_gateway.public_edge[0].id
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
  }
  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
}

resource "oci_core_security_list" "empty" {
  count          = var.create_network ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-empty-sl"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}

resource "oci_core_subnet" "oke" {
  count                      = var.create_network ? 1 : 0
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this[0].id
  cidr_block                 = var.oke_subnet_cidr
  display_name               = "${var.project_name}-oke-private"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private[0].id
  security_list_ids          = [oci_core_security_list.empty[0].id]
  freeform_tags              = var.freeform_tags
  defined_tags               = var.defined_tags
}

resource "oci_core_subnet" "data" {
  count                      = var.create_network ? 1 : 0
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this[0].id
  cidr_block                 = var.data_subnet_cidr
  display_name               = "${var.project_name}-data-private"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private[0].id
  security_list_ids          = [oci_core_security_list.empty[0].id]
  freeform_tags              = var.freeform_tags
  defined_tags               = var.defined_tags
}

resource "oci_core_subnet" "edge" {
  count                      = var.create_network ? 1 : 0
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this[0].id
  cidr_block                 = var.edge_subnet_cidr
  display_name               = "${var.project_name}-edge-${var.public_ingress_enabled ? "public" : "private"}"
  prohibit_public_ip_on_vnic = !var.public_ingress_enabled
  route_table_id             = var.public_ingress_enabled ? oci_core_route_table.edge[0].id : oci_core_route_table.private[0].id
  security_list_ids          = [oci_core_security_list.empty[0].id]
  freeform_tags              = var.freeform_tags
  defined_tags               = var.defined_tags
}

resource "oci_core_subnet" "smoke" {
  count                      = var.create_network ? 1 : 0
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this[0].id
  cidr_block                 = var.smoke_vm_subnet_cidr
  display_name               = "${var.project_name}-smoke-private"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private[0].id
  security_list_ids          = [oci_core_security_list.empty[0].id]
  freeform_tags              = var.freeform_tags
  defined_tags               = var.defined_tags
}

resource "oci_core_network_security_group" "oke" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-oke-nsg"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}
resource "oci_core_network_security_group" "data" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-data-nsg"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}
resource "oci_core_network_security_group" "smoke" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this[0].id
  display_name   = "${var.project_name}-smoke-nsg"
  freeform_tags  = var.freeform_tags
  defined_tags   = var.defined_tags
}
