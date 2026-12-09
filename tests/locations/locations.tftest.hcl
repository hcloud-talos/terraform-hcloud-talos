mock_provider "hcloud" {
  mock_resource "hcloud_network" {
    defaults = { id = "123" }
  }
  mock_resource "hcloud_placement_group" {
    defaults = { id = "456" }
  }
  mock_resource "hcloud_ssh_key" {
    defaults = { id = "789" }
  }
  mock_resource "hcloud_floating_ip" {
    defaults = { id = "987" }
  }
  mock_data "hcloud_location" {
    defaults = { network_zone = "eu-central" }
  }
}

mock_provider "tls" {
  mock_resource "tls_private_key" {
    defaults = { public_key_openssh = "mock-ssh-public-key" }
  }
}

mock_provider "talos" {
  mock_data "talos_machine_configuration" {
    defaults = { machine_configuration = "mock-machine-config" }
  }
}

variables {
  hcloud_token       = "test-token"
  cluster_name       = "test"
  talos_version      = "v1.14.3"
  kubernetes_version = "1.35.0"
  location_name      = "nbg1"
  enable_ipv6        = true
  enable_floating_ip = true
  control_plane_nodes = [
    { id = 3, type = "cx23" },
    { id = 1, type = "cx23" },
    { id = 2, type = "cx23", location = null },
  ]
  worker_nodes = [
    { id = 2, type = "cx23", location = null },
    { id = 1, type = "cx23" },
  ]
}

run "omitted_and_null_locations_use_global_location" {
  command = plan

  assert {
    condition = (
      [for server in hcloud_server.control_planes : server.location] == ["nbg1", "nbg1", "nbg1"] &&
      [for ip in hcloud_primary_ip.control_plane_ipv4 : ip.location] == ["nbg1", "nbg1", "nbg1"] &&
      [for ip in hcloud_primary_ip.control_plane_ipv6 : ip.location] == ["nbg1", "nbg1", "nbg1"] &&
      [for server in hcloud_server.workers : server.location] == ["nbg1", "nbg1"] &&
      [for ip in hcloud_primary_ip.worker_ipv4 : ip.location] == ["nbg1", "nbg1"] &&
      [for ip in hcloud_primary_ip.worker_ipv6 : ip.location] == ["nbg1", "nbg1"]
    )
    error_message = "Omitted and null node locations must keep VMs and both primary IP families in the global location."
  }
}

run "per_node_locations_follow_stable_ids" {
  command = plan
  variables {
    location_name = "fsn1"
    control_plane_nodes = [
      { id = 3, type = "cx23", location = "hel1" },
      { id = 1, type = "cx23", location = "nbg1" },
      { id = 2, type = "cx23" },
    ]
    worker_nodes = [
      { id = 2, type = "cx23", location = "nbg1" },
      { id = 3, type = "cx23", location = null },
      { id = 1, type = "cx23", location = "hel1" },
    ]
  }

  assert {
    condition = (
      [for server in hcloud_server.control_planes : server.location] == ["nbg1", "fsn1", "hel1"] &&
      [for ip in hcloud_primary_ip.control_plane_ipv4 : ip.location] == ["nbg1", "fsn1", "hel1"] &&
      [for ip in hcloud_primary_ip.control_plane_ipv6 : ip.location] == ["nbg1", "fsn1", "hel1"] &&
      [for server in hcloud_server.workers : server.location] == ["hel1", "nbg1", "fsn1"] &&
      [for ip in hcloud_primary_ip.worker_ipv4 : ip.location] == ["hel1", "nbg1", "fsn1"] &&
      [for ip in hcloud_primary_ip.worker_ipv6 : ip.location] == ["hel1", "nbg1", "fsn1"]
    )
    error_message = "VMs and both primary IP families must follow each stable node ID's location, regardless of input order."
  }

  assert {
    condition = (
      hcloud_network_subnet.nodes[0].network_zone == "eu-central" &&
      hcloud_floating_ip.control_plane_ipv4[0].home_location == "fsn1"
    )
    error_message = "Node overrides must not change the global subnet zone or Floating IP home location."
  }
}

run "reject_unsupported_locations" {
  command = plan
  variables {
    control_plane_nodes = [{ id = 1, type = "cx23", location = "unsupported" }]
    worker_nodes        = [{ id = 1, type = "cx23", location = "" }]
  }
  expect_failures = [hcloud_server.control_planes, hcloud_server.workers]
}

run "reject_cross_zone_locations" {
  command = plan
  variables {
    control_plane_nodes = [{ id = 1, type = "cx23", location = "ash" }]
    worker_nodes        = [{ id = 1, type = "cx23", location = "sin" }]
  }
  expect_failures = [hcloud_server.control_planes, hcloud_server.workers]
}
