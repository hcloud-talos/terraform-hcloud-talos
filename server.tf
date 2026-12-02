locals {
  cluster_prefix = var.cluster_prefix ? "${var.cluster_name}-" : ""

  control_plane_count = length(var.control_plane_nodes)
  worker_count        = length(var.worker_nodes)

  control_plane_nodes_by_id = {
    for node in var.control_plane_nodes : node.id => merge(node, {
      location = node.location == null ? var.location_name : node.location
    })
  }
  worker_nodes_by_id = {
    for node in var.worker_nodes : node.id => merge(node, {
      location = node.location == null ? var.location_name : node.location
    })
  }

  control_planes = [
    for i in range(1, local.control_plane_count + 1) : {
      index       = i - 1
      name        = "${local.cluster_prefix}control-plane-${i}"
      server_type = local.control_plane_nodes_by_id[i].type
      location    = local.control_plane_nodes_by_id[i].location
      image_id = (
        substr(local.control_plane_nodes_by_id[i].type, 0, 3) == "cax" ?
        local.arm_image_id :
        local.x86_image_id
      )
      iso_id = (
        substr(local.control_plane_nodes_by_id[i].type, 0, 3) == "cax" ?
        local.arm_iso_id :
        local.x86_iso_id
      )
      ipv4_public        = can(local.control_plane_public_ipv4_list[i - 1]) ? local.control_plane_public_ipv4_list[i - 1] : null
      ipv6_public        = var.enable_ipv6 ? local.control_plane_public_ipv6_list[i - 1] : null
      ipv6_public_subnet = var.enable_ipv6 ? local.control_plane_public_ipv6_subnet_list[i - 1] : null
      ipv4_private       = local.control_plane_private_ipv4_list[i - 1]
      labels             = local.control_plane_nodes_by_id[i].labels
      taints             = local.control_plane_nodes_by_id[i].taints
    }
  ]

  workers = [
    for i in range(1, local.worker_count + 1) : {
      index       = i - 1
      name        = "${local.cluster_prefix}worker-${i}"
      server_type = local.worker_nodes_by_id[i].type
      location    = local.worker_nodes_by_id[i].location
      image_id = (
        substr(local.worker_nodes_by_id[i].type, 0, 3) == "cax" ?
        local.arm_image_id :
        local.x86_image_id
      )
      iso_id = (
        substr(local.worker_nodes_by_id[i].type, 0, 3) == "cax" ?
        local.arm_iso_id :
        local.x86_iso_id
      )
      ipv4_public        = can(local.worker_public_ipv4_list[i - 1]) ? local.worker_public_ipv4_list[i - 1] : null
      ipv6_public        = var.enable_ipv6 ? local.worker_public_ipv6_list[i - 1] : null
      ipv6_public_subnet = var.enable_ipv6 ? local.worker_public_ipv6_subnet_list[i - 1] : null
      ipv4_private       = local.worker_private_ipv4_list[i - 1]
      labels             = local.worker_nodes_by_id[i].labels
      taints             = local.worker_nodes_by_id[i].taints
    }
  ]
}

resource "tls_private_key" "ssh_key" {
  count     = var.ssh_public_key == null ? 1 : 0
  algorithm = "ED25519"
}

resource "hcloud_ssh_key" "this" {
  name       = "${local.cluster_prefix}default"
  public_key = coalesce(var.ssh_public_key, can(tls_private_key.ssh_key[0].public_key_openssh) ? tls_private_key.ssh_key[0].public_key_openssh : null)
  labels = {
    "cluster" = var.cluster_name
  }
}

resource "hcloud_server" "control_planes" {
  for_each           = { for control_plane in local.control_planes : control_plane.name => control_plane }
  location           = each.value.location
  name               = each.value.name
  image              = each.value.image_id
  iso                = each.value.iso_id
  server_type        = each.value.server_type
  user_data          = data.talos_machine_configuration.control_plane[each.value.name].machine_configuration
  ssh_keys           = [hcloud_ssh_key.this.id]
  placement_group_id = hcloud_placement_group.control_plane.id

  labels = merge({
    "cluster"     = var.cluster_name,
    "role"        = "control-plane",
    "server_type" = each.value.server_type
  }, each.value.labels)

  firewall_ids = [
    local.firewall_id
  ]

  public_net {
    ipv4_enabled = !var.disable_public_ipv4
    ipv4         = !var.disable_public_ipv4 ? hcloud_primary_ip.control_plane_ipv4[each.value.index].id : null
    ipv6_enabled = var.enable_ipv6
    ipv6         = var.enable_ipv6 ? hcloud_primary_ip.control_plane_ipv6[each.value.index].id : null
  }

  network {
    network_id = local.network_id
    ip         = each.value.ipv4_private
    alias_ips  = [] # fix for https://github.com/hetznercloud/terraform-provider-hcloud/issues/650
  }

  depends_on = [
    hcloud_network_subnet.nodes,
    data.talos_machine_configuration.control_plane
  ]

  lifecycle {
    precondition {
      condition     = contains(keys(local.location_network_zones), each.value.location)
      error_message = "Unsupported node location for control_plane_nodes[id=${each.value.index + 1}]=${jsonencode(each.value.location)}. Use a supported Hetzner Cloud location, or omit/set null to use the global location_name."
    }
    precondition {
      condition     = try(local.location_network_zones[each.value.location] == local.location_network_zones[var.location_name], true)
      error_message = "control_plane_nodes[id=${each.value.index + 1}]=${jsonencode(each.value.location)} must use the same Hetzner network zone as global location_name (${var.location_name}). Cross-network-zone networking is not supported."
    }
    ignore_changes = [
      user_data,
      image,
      iso,
      network, # Talos manages the control-plane VIP; this also ignores network ID and IP changes.
    ]
  }
}

resource "hcloud_server" "workers" {
  for_each           = { for worker in local.workers : worker.name => worker }
  location           = each.value.location
  name               = each.value.name
  image              = each.value.image_id
  iso                = each.value.iso_id
  server_type        = each.value.server_type
  user_data          = data.talos_machine_configuration.worker[each.value.name].machine_configuration
  ssh_keys           = [hcloud_ssh_key.this.id]
  placement_group_id = hcloud_placement_group.worker.id

  labels = merge({
    "cluster"     = var.cluster_name,
    "role"        = "worker",
    "server_type" = each.value.server_type
  }, each.value.labels)

  firewall_ids = [
    local.firewall_id
  ]

  public_net {
    ipv4_enabled = !var.disable_public_ipv4
    ipv4         = !var.disable_public_ipv4 ? hcloud_primary_ip.worker_ipv4[each.value.index].id : null
    ipv6_enabled = var.enable_ipv6
    ipv6         = var.enable_ipv6 ? hcloud_primary_ip.worker_ipv6[each.value.index].id : null
  }

  network {
    network_id = local.network_id
    ip         = each.value.ipv4_private
    alias_ips  = [] # fix for https://github.com/hetznercloud/terraform-provider-hcloud/issues/650
  }

  depends_on = [
    hcloud_network_subnet.nodes,
    data.talos_machine_configuration.worker
  ]

  lifecycle {
    precondition {
      condition     = contains(keys(local.location_network_zones), each.value.location)
      error_message = "Unsupported node location for worker_nodes[id=${each.value.index + 1}]=${jsonencode(each.value.location)}. Use a supported Hetzner Cloud location, or omit/set null to use the global location_name."
    }
    precondition {
      condition     = try(local.location_network_zones[each.value.location] == local.location_network_zones[var.location_name], true)
      error_message = "worker_nodes[id=${each.value.index + 1}]=${jsonencode(each.value.location)} must use the same Hetzner network zone as global location_name (${var.location_name}). Cross-network-zone networking is not supported."
    }
    ignore_changes = [
      user_data,
      image,
      iso,
    ]
  }
}
