variable "location_name" {
  type        = string
  description = <<EOF
    The default physical location for nodes and their primary IPs.
    This also selects the shared subnet network zone and Floating IP home location.
    Individual nodes can override this with location in the same network zone.
    Possible values: fsn1, nbg1, hel1, ash, hil, sin
  EOF
  validation {
    condition     = contains(data.hcloud_locations.all.locations[*].name, var.location_name)
    error_message = "Invalid location name."
  }
}

data "hcloud_locations" "all" {}

locals {
  allowed_locations = [
    for location in data.hcloud_locations.all.locations : location.name
    if location.network_zone == data.hcloud_location.selected.network_zone
  ]
}

data "hcloud_location" "selected" {
  name = var.location_name
}
