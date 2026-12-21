# General
variable "hcloud_token" {
  type        = string
  description = "The Hetzner Cloud API token."
  sensitive   = true
}

variable "hcloud_poll_interval" {
  type        = string
  default     = null
  description = <<EOF
    Optional. Interval in which the Hetzner Cloud provider polls running actions, for example `2s`.
    Defaults to the provider default (`500ms`). Increase it if you hit Hetzner API rate limits.
  EOF

  validation {
    condition     = var.hcloud_poll_interval == null ? true : can(regex("^([0-9]+(\\.[0-9]+)?(ns|us|µs|ms|s|m|h))+$", var.hcloud_poll_interval))
    error_message = "hcloud_poll_interval must be a duration such as 500ms, 2s, or 1m."
  }
}

variable "hcloud_poll_function" {
  type        = string
  default     = null
  description = <<EOF
    Optional. Polling function of the Hetzner Cloud provider: `constant` or `exponential`.
    Defaults to the provider default (`exponential`).
  EOF

  validation {
    condition     = var.hcloud_poll_function == null ? true : contains(["constant", "exponential"], var.hcloud_poll_function)
    error_message = "hcloud_poll_function must be constant or exponential."
  }
}

variable "cluster_name" {
  type        = string
  description = "The name of the cluster."
}

variable "cluster_domain" {
  type        = string
  default     = "cluster.local"
  description = <<EOF
    The Kubernetes cluster DNS domain.

    Note: This is often set to an internal-only domain (default: `cluster.local`). If you also want a stable internal
    Kubernetes API hostname that resolves from your workstation/VPN, set `cluster_api_host_private` (and create the
    corresponding private/split-horizon DNS record) instead of relying on `kube.[cluster_domain]`.
  EOF
}

variable "cluster_api_host_private" {
  type        = string
  default     = null
  description = <<EOF
    Optional. Internal DNS hostname for the Kubernetes API endpoint used as Talos `cluster_endpoint`.

    Defaults to `kube.[cluster_domain]`.
    Set this to a hostname that also resolves from your workstation/VPN (e.g., `kube.8log.de`) to avoid client-side
    DNS issues when Talos embeds the internal endpoint into the generated kubeconfig.

    If `enable_alias_ip = true` (default), this module automatically maps the private VIP to this hostname via
    `/etc/hosts` on each node. If `enable_alias_ip = false`, you must provide a working private DNS record yourself.
  EOF

  validation {
    condition = var.cluster_api_host_private == null || (
      var.cluster_api_host_private == trimspace(var.cluster_api_host_private) &&
      trimspace(var.cluster_api_host_private) != "" &&
      length(regexall("://", var.cluster_api_host_private)) == 0 &&
      length(regexall(":", var.cluster_api_host_private)) == 0 &&
      can(regex("^[0-9A-Za-z]([0-9A-Za-z-]*[0-9A-Za-z])?(\\.[0-9A-Za-z]([0-9A-Za-z-]*[0-9A-Za-z])?)*$", var.cluster_api_host_private))
    )

    error_message = "cluster_api_host_private must be null or a non-empty DNS hostname without scheme or port (example: kube.example.com)."
  }
}

variable "cluster_prefix" {
  type        = bool
  default     = false
  description = "Prefix Hetzner Cloud resources with the cluster name."
}

variable "cluster_api_host" {
  type        = string
  description = <<EOF
    Optional. A stable DNS hostname for the public Kubernetes API endpoint (e.g., `kube.mydomain.com`).
    If set, you MUST configure a DNS A record for this hostname pointing to your desired public entrypoint
    (e.g., Floating IP, TCP load balancer IP). This hostname will be embedded in the cluster's certificates (SANs).

    Note: The Kubernetes API uses mutual TLS. Use a TCP load balancer (pass-through), not an HTTP/TLS-terminating load balancer.

    If not set, the generated kubeconfig will use an IP address based on `kubeconfig_endpoint_mode`.
    Internal cluster communication often uses the internal API hostname (see `cluster_api_host_private`),
    which is handled automatically via /etc/hosts if `enable_alias_ip = true`.
  EOF
  default     = null

  validation {
    condition = var.cluster_api_host == null || (
      var.cluster_api_host == trimspace(var.cluster_api_host) &&
      trimspace(var.cluster_api_host) != "" &&
      length(regexall("://", var.cluster_api_host)) == 0 &&
      length(regexall(":", var.cluster_api_host)) == 0 &&
      can(regex("^[0-9A-Za-z]([0-9A-Za-z-]*[0-9A-Za-z])?(\\.[0-9A-Za-z]([0-9A-Za-z-]*[0-9A-Za-z])?)*$", var.cluster_api_host))
    )

    error_message = "cluster_api_host must be null or a non-empty hostname/IP without scheme or port (example: kube.example.com)."
  }
}

variable "kubeconfig_endpoint_mode" {
  type    = string
  default = "public_ip"
  validation {
    condition     = contains(["public_ip", "private_ip", "public_endpoint", "private_endpoint"], var.kubeconfig_endpoint_mode)
    error_message = "Invalid kubeconfig_endpoint_mode. Valid values: public_ip, private_ip, public_endpoint, private_endpoint."
  }
  description = <<EOF
    Configure which endpoint host is written into the generated `kubeconfig`.

    Recommended:
    - Use `public_endpoint` (with a TCP load balancer or DNS records) for HA control planes.
    - Use `private_ip` or `private_endpoint` when you access the cluster over VPN/private networking.

    Values:
    - `public_ip`: Use the public IP of the first control plane (or the Floating IP if enabled).
    - `private_ip`: Use the private Alias IP (VIP) when enabled, otherwise the first control plane private IP.
    - `public_endpoint`: Use `cluster_api_host` (requires it to be set).
    - `private_endpoint`: Use `cluster_api_host_private` (requires it to be set).
  EOF
}

variable "bootstrap_endpoint_mode" {
  type    = string
  default = "public_ip"
  validation {
    condition     = contains(["public_ip", "private_ip"], var.bootstrap_endpoint_mode)
    error_message = "Invalid bootstrap_endpoint_mode. Valid values: public_ip, private_ip."
  }
  description = <<EOF
    Configure how Terraform reaches Talos during bootstrap, kubeconfig retrieval, and health checks.

    Values:
    - `public_ip`: Use the first control plane public IP (default, backward compatible).
    - `private_ip`: Use the first control plane private IP (requires VPN/private network access).
  EOF
}

variable "talosconfig_endpoints_mode" {
  type    = string
  default = "public_ip"
  validation {
    condition     = contains(["public_ip", "private_ip", "public_endpoint", "private_endpoint"], var.talosconfig_endpoints_mode)
    error_message = "Invalid talosconfig_endpoints_mode. Valid values: public_ip, private_ip, public_endpoint, private_endpoint."
  }
  validation {
    condition     = var.talosconfig_endpoints_mode != "public_endpoint" || var.cluster_api_host != null
    error_message = "talosconfig_endpoints_mode = \"public_endpoint\" requires cluster_api_host to be set."
  }
  validation {
    condition     = var.talosconfig_endpoints_mode != "private_endpoint" || var.cluster_api_host_private != null
    error_message = "talosconfig_endpoints_mode = \"private_endpoint\" requires cluster_api_host_private to be set."
  }
  description = <<EOF
    Configure which endpoints are written into the generated `talosconfig` as Talos API endpoints.

    Recommended:
    - Prefer `public_ip` or `private_ip` (direct per-node Talos endpoints).
    - Use endpoint hostname modes only when you intentionally proxy/load-balance Talos API traffic.

    Values:
    - `public_ip`: Use public IPs of all control plane nodes.
    - `private_ip`: Use private IPs of all control plane nodes.
    - `public_endpoint`: Use `cluster_api_host` (requires it to be set).
    - `private_endpoint`: Use `cluster_api_host_private` (requires it to be set).
  EOF
}

# Firewall
variable "firewall_id" {
  type        = string
  default     = null
  description = <<EOF
    ID of an existing Hetzner Cloud firewall to use instead of creating one.
    When set, the module will not create a firewall and will use this ID instead.
    This is useful to avoid chicken-and-egg issues when your IP changes:
    manage the firewall externally and pass its ID here.
  EOF
}

variable "firewall_attachment_mode" {
  type        = string
  default     = "per_server"
  description = <<EOF
    How the module firewall attaches to cluster servers.

    - "per_server" (default, backward-compatible): attached via
      `firewall_ids = [local.firewall_id]` on each hcloud_server.
    - "label_selector": attached via `apply_to.label_selector` on the firewall;
      servers receive no per-resource firewall_ids. Use this when you also need
      to attach OTHER firewalls (e.g., an external public-facing firewall)
      via label selector to the same servers — Hetzner refuses per-server
      firewall_ids modifications once any label-selector binding exists on the
      same firewall (`firewall_managed_by_label_selector`).
  EOF
  validation {
    condition     = contains(["per_server", "label_selector"], var.firewall_attachment_mode)
    error_message = "firewall_attachment_mode must be \"per_server\" or \"label_selector\"."
  }
}

variable "firewall_use_current_ip" {
  type        = bool
  default     = false
  description = <<EOF
    If true, the current IP address will be used as the source for the firewall rules.
    ATTENTION: to determine the current IP, requests to public services are made:
    - IPv4 address is always fetched from https://ipv4.icanhazip.com
    - IPv6 address is only fetched from https://ipv6.icanhazip.com if enable_ipv6 = true
  EOF
}

variable "extra_firewall_rules" {
  type        = list(any)
  default     = []
  description = "Additional firewall rules to apply to the cluster."
}

variable "firewall_kube_api_source" {
  type        = list(string)
  default     = null
  description = <<EOF
    Source networks that have Kube API access to the servers.
    If null (default), the all traffic is blocked.
    If set, this overrides the firewall_use_current_ip setting.
  EOF
}

variable "firewall_talos_api_source" {
  type        = list(string)
  default     = null
  description = <<EOF
    Source networks that have Talos API access to the servers.
    If null (default), the all traffic is blocked.
    If set, this overrides the firewall_use_current_ip setting.
  EOF
}

# Network
variable "enable_floating_ip" {
  type        = bool
  default     = false
  description = "If true, a floating IP will be created and assigned to the control plane nodes."
}

variable "enable_alias_ip" {
  type        = bool
  default     = true
  description = <<EOF
    If true, a private alias IP (defaulting to the .100 address within `node_ipv4_cidr`) will be configured on the control plane nodes.
    This enables a stable internal IP for the Kubernetes API server, reachable via the internal API hostname.
    The module automatically configures `/etc/hosts` on nodes to resolve the internal API hostname (defaults to `kube.[cluster_domain]`) to this alias IP.
  EOF
}

variable "floating_ip" {
  type = object({
    id = number,
  })
  default     = null
  description = <<EOF
    The Floating IP (ID) to use for the control plane nodes.
    If null (default), a new floating IP will be created.
    (using object because of https://github.com/hashicorp/terraform/issues/26755)
  EOF
}

variable "enable_ipv6" {
  type        = bool
  default     = false
  description = <<EOF
    If true, the servers will have an IPv6 address.
    IPv4/IPv6 dual-stack is actually not supported, it keeps being an IPv4 single stack. PRs welcome!
  EOF
}

variable "disable_public_ipv4" {
  type        = bool
  default     = false
  description = <<EOF
    If true, do not assign public IPv4 addresses to control plane and worker nodes.

    Requires `bootstrap_endpoint_mode = "private_ip"` and private network reachability
    from the Terraform runner (for example via site-to-site VPN or a bastion host).
  EOF

  validation {
    condition     = !var.disable_public_ipv4 || var.bootstrap_endpoint_mode == "private_ip"
    error_message = "disable_public_ipv4 requires bootstrap_endpoint_mode = \"private_ip\"."
  }
}

variable "enable_kube_span" {
  type        = bool
  default     = false
  description = "If true, the KubeSpan Feature (with \"Kubernetes registry\" mode) will be enabled."
}

variable "network_ipv4_cidr" {
  description = "The main network cidr that all subnets will be created upon."
  type        = string
  default     = "10.0.0.0/16"
}

variable "node_ipv4_cidr" {
  description = "Node CIDR, used for the nodes (control plane and worker nodes) in the cluster."
  type        = string
  default     = "10.0.1.0/24"
}

variable "pod_ipv4_cidr" {
  description = "Pod CIDR, used for the pods in the cluster."
  type        = string
  default     = "10.0.16.0/20"
}

variable "service_ipv4_cidr" {
  description = "Service CIDR, used for the services in the cluster."
  type        = string
  default     = "10.0.8.0/21"
}

variable "network_id" {
  type        = string
  default     = null
  description = <<EOF
    Optional. ID of an existing Hetzner Cloud network to use instead of creating one.
    When set, the module will not create a new network or subnet — both must already exist.
    Use this for VPN site-to-site setups where the network is shared between modules
    (e.g., a separate infra module creates the network, and both the cluster and VPN
    gateway modules consume it).

    The existing subnet must match `node_ipv4_cidr`.
  EOF

  validation {
    condition     = var.network_id == null || try(tonumber(var.network_id), null) != null
    error_message = "network_id must be a valid Hetzner Cloud network ID (numeric)."
  }
}

variable "network_routes" {
  type = list(object({
    destination = string
    gateway     = string
  }))
  default     = []
  description = <<EOF
    Optional. Network routes to add to the Hetzner Cloud network.
    Useful for VPN site-to-site setups where VPN clients are in a different subnet.
    Each route must specify a destination CIDR and a gateway IP (the private IP
    of the VPN gateway VM within the same network).

    Example:
    [
      { destination = "10.8.0.0/24", gateway = "10.0.1.250" }
    ]
  EOF
}

# Server
variable "talos_version" {
  type        = string
  nullable    = false
  description = "The Talos version for generated configuration and installer images. Use vMAJOR.MINOR.PATCH from SUPPORTED_VERSIONS.md. The boot image must use the same version."

  validation {
    condition = anytrue([
      for parts in regexall("^v${local.stable_version_pattern}$", var.talos_version) : try(
        tonumber(parts[2]) >= local.supported_talos_versions[join(".", slice(parts, 0, 2))].minimum_patch,
        false,
      )
    ])
    error_message = "Unsupported talos_version. Use ${local.supported_talos_description}. Prereleases, build metadata, and other minor versions are not supported."
  }
}

variable "ssh_public_key" {
  description = <<EOF
    The public key to be set in the servers. This key is used by Hetzner Cloud for initial server provisioning
    and for accessing the server in rescue mode. While Talos itself does not use this key for cluster operations,
    providing one prevents Hetzner from sending login credentials via email.
    If you don't set it, a dummy key will be generated and used.
  EOF
  type        = string
  default     = null
  sensitive   = true
}

variable "control_plane_nodes" {
  type = list(object({
    id       = number
    type     = string
    location = optional(string)
    labels   = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
  }))
  description = <<EOF
    List of control plane node configurations.

    Each entry represents one control plane node.
    The total number of control planes must be odd (1, 3, 5) and at most 5.

    - id: Stable node id starting at 1 (used for naming and IP allocation).
    - type: Server type (cpx11, cpx12, cpx21, cpx22, cpx31, cpx32, cpx41, cpx42, cpx51, cpx52, cpx62, cax11, cax21, cax31, cax41, ccx13, ccx23, ccx33, ccx43, ccx53, ccx63, cx22, cx23, cx32, cx33, cx42, cx43, cx52, cx53)
    - location: Optional physical location for the node and its primary IPs. Omitted or null uses the global location_name. Must use the same Hetzner network zone.
    - labels: Map of Kubernetes labels to apply to this node (default: {})
    - taints: List of Kubernetes taints to apply to this node (default: [])

    Changing an existing node's physical location replaces its VM and primary IPs; this is not a rolling migration.
  EOF
  validation {
    condition     = length(var.control_plane_nodes) % 2 == 1 && length(var.control_plane_nodes) <= 5
    error_message = "The number of control plane nodes must be an odd number (1, 3, 5) and at most 5."
  }
  validation {
    condition = alltrue([
      for node in var.control_plane_nodes : contains([
        "cpx11", "cpx12", "cpx21", "cpx22", "cpx31", "cpx32", "cpx41", "cpx42", "cpx51", "cpx52", "cpx62",
        "cax11", "cax21", "cax31", "cax41",
        "ccx13", "ccx23", "ccx33", "ccx43", "ccx53", "ccx63",
        "cx22", "cx23", "cx32", "cx33", "cx42", "cx43", "cx52", "cx53"
      ], node.type)
    ])
    error_message = "Invalid control plane server type in control_plane_nodes."
  }
  validation {
    condition = (
      length(setsubtract(
        toset([for node in var.control_plane_nodes : node.id]),
        toset(range(1, length(var.control_plane_nodes) + 1))
      )) == 0 &&
      length(setsubtract(
        toset(range(1, length(var.control_plane_nodes) + 1)),
        toset([for node in var.control_plane_nodes : node.id])
      )) == 0
    )
    error_message = "control_plane_nodes id must be unique and contiguous starting at 1 (1..N)."
  }
  validation {
    condition = alltrue(flatten([
      for node in var.control_plane_nodes : [
        for taint in node.taints : contains(["NoSchedule", "PreferNoSchedule", "NoExecute"], taint.effect)
      ]
    ]))
    error_message = "Invalid taint effect in control_plane_nodes. Allowed values: NoSchedule, PreferNoSchedule, NoExecute."
  }
}


variable "control_plane_allow_schedule" {
  type        = bool
  default     = false
  description = <<EOF
    If true, control plane nodes will be schedulable (i.e., can run workloads).
    If false (default), control plane nodes will be tainted to prevent scheduling of regular workloads.
    Note: If you set worker_nodes = [], control plane nodes will automatically be schedulable regardless of this setting.
  EOF
}

variable "worker_nodes" {
  type = list(object({
    id       = number
    type     = string
    location = optional(string)
    labels   = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
  }))
  default     = []
  description = <<EOF
    List of worker node configurations.

    Each entry represents one worker node.

    - id: Stable node id starting at 1 (used for naming and IP allocation).
    - type: Server type (cpx11, cpx12, cpx21, cpx22, cpx31, cpx32, cpx41, cpx42, cpx51, cpx52, cpx62, cax11, cax21, cax31, cax41, ccx13, ccx23, ccx33, ccx43, ccx53, ccx63, cx22, cx23, cx32, cx33, cx42, cx43, cx52, cx53)
    - location: Optional physical location for the node and its primary IPs. Omitted or null uses the global location_name. Must use the same Hetzner network zone.
    - labels: Map of Kubernetes labels to apply to this node (default: {})
    - taints: List of Kubernetes taints to apply to this node (default: [])

    Changing an existing node's physical location replaces its VM and primary IPs; this is not a rolling migration.
    
    Example:
    worker_nodes = [
      {
        id   = 1
        type = "cx22"
      },
      {
        id    = 2
        type   = "cax21"
        labels = {
          "node.kubernetes.io/arch" = "arm64"
        }
        taints = [
          {
            key    = "workload-type"
            value  = "gpu"
            effect = "NoSchedule"
          }
        ]
      }
    ]
  EOF
  validation {
    condition = alltrue([
      for node in var.worker_nodes : contains([
        "cpx11", "cpx12", "cpx21", "cpx22", "cpx31", "cpx32", "cpx41", "cpx42", "cpx51", "cpx52", "cpx62",
        "cax11", "cax21", "cax31", "cax41",
        "ccx13", "ccx23", "ccx33", "ccx43", "ccx53", "ccx63",
        "cx22", "cx23", "cx32", "cx33", "cx42", "cx43", "cx52", "cx53"
      ], node.type)
    ])
    error_message = "Invalid worker server type in worker_nodes."
  }
  validation {
    condition = (
      length(setsubtract(
        toset([for node in var.worker_nodes : node.id]),
        toset(range(1, length(var.worker_nodes) + 1))
      )) == 0 &&
      length(setsubtract(
        toset(range(1, length(var.worker_nodes) + 1)),
        toset([for node in var.worker_nodes : node.id])
      )) == 0
    )
    error_message = "worker_nodes id must be unique and contiguous starting at 1 (1..N)."
  }
  validation {
    condition = alltrue(flatten([
      for node in var.worker_nodes : [
        for taint in node.taints : contains(["NoSchedule", "PreferNoSchedule", "NoExecute"], taint.effect)
      ]
    ]))
    error_message = "Invalid taint effect in worker_nodes. Allowed values: NoSchedule, PreferNoSchedule, NoExecute."
  }
  validation {
    condition     = length(var.worker_nodes) <= 99
    error_message = "Total number of worker nodes must be less than 100."
  }
}

variable "disable_x86" {
  type        = bool
  default     = false
  description = "Skip automatic x86 image lookup and ISO attachment. Supplied image IDs are still used. This does not disable x86 nodes."
}

variable "disable_arm" {
  type        = bool
  default     = false
  description = "Skip automatic ARM image lookup and ISO attachment. Supplied image IDs are still used. This does not disable ARM nodes."
}

variable "talos_image_x86" {
  type = object({
    id = string
  })
  default     = null
  description = <<EOF
    Optional x86 image configuration. Set id to a Hetzner Cloud image ID.
    The object must be known during planning; its ID can remain unknown until apply.
    Supply only one source per architecture. Do not combine this object with legacy ID inputs.
  EOF
  validation {
    condition     = var.talos_image_x86 == null ? true : can(regex("^[0-9]+$", var.talos_image_x86.id))
    error_message = "talos_image_x86.id must be a numeric image ID string, not null or empty."
  }
  validation {
    condition     = var.talos_image_x86 == null || (var.talos_image_id_x86 == null && var.talos_iso_id_x86 == null)
    error_message = "Do not combine talos_image_x86 with talos_image_id_x86 or talos_iso_id_x86."
  }
}

variable "talos_image_arm" {
  type = object({
    id = string
  })
  default     = null
  description = <<EOF
    Optional ARM image configuration. Set id to a Hetzner Cloud image ID.
    The object must be known during planning; its ID can remain unknown until apply.
    Supply only one source per architecture. Do not combine this object with legacy ID inputs.
  EOF
  validation {
    condition     = var.talos_image_arm == null ? true : can(regex("^[0-9]+$", var.talos_image_arm.id))
    error_message = "talos_image_arm.id must be a numeric image ID string, not null or empty."
  }
  validation {
    condition     = var.talos_image_arm == null || (var.talos_image_id_arm == null && var.talos_iso_id_arm == null)
    error_message = "Do not combine talos_image_arm with talos_image_id_arm or talos_iso_id_arm."
  }
}

variable "talos_iso_x86" {
  type = object({
    id = string
  })
  default     = null
  description = <<EOF
    Optional x86 ISO configuration. Set id to a Hetzner Cloud ISO ID.
    The object must be known during planning; its ID can remain unknown until apply.
    Supply only one source per architecture. Do not combine this object with an image object or legacy ID inputs.
  EOF
  validation {
    condition     = var.talos_iso_x86 == null ? true : can(regex("^[0-9]+$", var.talos_iso_x86.id))
    error_message = "talos_iso_x86.id must be a numeric ISO ID string, not null or empty."
  }
  validation {
    condition = var.talos_iso_x86 == null || (
      var.talos_image_x86 == null && var.talos_image_id_x86 == null && var.talos_iso_id_x86 == null
    )
    error_message = "Do not combine talos_iso_x86 with talos_image_x86, talos_image_id_x86, or talos_iso_id_x86."
  }
}

variable "talos_iso_arm" {
  type = object({
    id = string
  })
  default     = null
  description = <<EOF
    Optional ARM ISO configuration. Set id to a Hetzner Cloud ISO ID.
    The object must be known during planning; its ID can remain unknown until apply.
    Supply only one source per architecture. Do not combine this object with an image object or legacy ID inputs.
  EOF
  validation {
    condition     = var.talos_iso_arm == null ? true : can(regex("^[0-9]+$", var.talos_iso_arm.id))
    error_message = "talos_iso_arm.id must be a numeric ISO ID string, not null or empty."
  }
  validation {
    condition = var.talos_iso_arm == null || (
      var.talos_image_arm == null && var.talos_image_id_arm == null && var.talos_iso_id_arm == null
    )
    error_message = "Do not combine talos_iso_arm with talos_image_arm, talos_image_id_arm, or talos_iso_id_arm."
  }
}

variable "talos_image_id_x86" {
  type        = string
  default     = null
  description = <<EOF
    Legacy x86 image ID input. Prefer talos_image_x86 = { id = ... } for new configurations.
    This ID must be known during planning when it controls automatic image lookup.
    A supplied ID skips automatic image lookup. List image IDs with `hcloud image list`.
  EOF
  validation {
    condition     = var.talos_image_id_x86 == null || can(regex("^[0-9]+$", var.talos_image_id_x86))
    error_message = "talos_image_id_x86 must be a numeric image ID string (for example: \"123456\") or null."
  }
}

variable "talos_image_id_arm" {
  type        = string
  default     = null
  description = <<EOF
    Legacy ARM image ID input. Prefer talos_image_arm = { id = ... } for new configurations.
    This ID must be known during planning when it controls automatic image lookup.
    A supplied ID skips automatic image lookup. List image IDs with `hcloud image list`.
  EOF
  validation {
    condition     = var.talos_image_id_arm == null || can(regex("^[0-9]+$", var.talos_image_id_arm))
    error_message = "talos_image_id_arm must be a numeric image ID string (for example: \"123456\") or null."
  }
}

variable "talos_iso_id_x86" {
  type        = string
  default     = null
  description = <<EOF
    Legacy x86 ISO ID input. Prefer talos_iso_x86 = { id = ... } for new configurations.
    This ID must be known during planning when it controls automatic image lookup.
    The ISO is attached unless disable_x86 is true. List ISO IDs with `hcloud iso list`.
  EOF
  validation {
    condition     = var.talos_iso_id_x86 == null || can(regex("^[0-9]+$", var.talos_iso_id_x86))
    error_message = "talos_iso_id_x86 must be a numeric ISO ID string (for example: \"122630\") or null."
  }
}

variable "talos_iso_id_arm" {
  type        = string
  default     = null
  description = <<EOF
    Legacy ARM ISO ID input. Prefer talos_iso_arm = { id = ... } for new configurations.
    This ID must be known during planning when it controls automatic image lookup.
    The ISO is attached unless disable_arm is true. List ISO IDs with `hcloud iso list`.
  EOF
  validation {
    condition     = var.talos_iso_id_arm == null || can(regex("^[0-9]+$", var.talos_iso_id_arm))
    error_message = "talos_iso_id_arm must be a numeric ISO ID string (for example: \"122629\") or null."
  }
}

# Talos
variable "kubelet_extra_args" {
  type        = map(string)
  default     = {}
  description = "Additional arguments to pass to kubelet."
}

variable "kube_api_extra_args" {
  type        = map(string)
  default     = {}
  description = "Additional arguments to pass to the kube-apiserver."
}

variable "kubernetes_version" {
  type        = string
  nullable    = false
  description = <<EOF
    The Kubernetes version, in MAJOR.MINOR.PATCH format without a v prefix.
    The version must match the Talos compatibility matrix in SUPPORTED_VERSIONS.md.
    Prereleases and build metadata are not supported.
    Check Cilium compatibility separately: https://docs.cilium.io/en/stable/network/kubernetes/compatibility/
  EOF

  validation {
    condition = !local.talos_version_supported || anytrue([
      for parts in regexall("^${local.stable_version_pattern}$", var.kubernetes_version) : try(
        tonumber(parts[0]) == 1 &&
        tonumber(parts[1]) >= local.talos_support.kubernetes_min_minor &&
        tonumber(parts[1]) <= local.talos_support.kubernetes_max_minor &&
        (tonumber(parts[1]) < local.talos_support.kubernetes_max_minor || tonumber(parts[2]) < 99),
        false,
      )
    ])
    error_message = format(
      "Unsupported kubernetes_version for %s. Use a stable Kubernetes version from 1.%s.0 through 1.%s.98, without a v prefix. See SUPPORTED_VERSIONS.md and check Cilium compatibility separately.",
      var.talos_version,
      try(tostring(local.talos_support.kubernetes_min_minor), "unknown"),
      try(tostring(local.talos_support.kubernetes_max_minor), "unknown"),
    )
  }
}

variable "sysctls_extra_args" {
  type        = map(string)
  default     = {}
  description = "Additional sysctls to set."
}

variable "kernel_modules_to_load" {
  type = list(object({
    name       = string
    parameters = optional(list(string))
  }))
  default     = null
  description = "List of kernel modules to load."
}

variable "talos_control_plane_extra_config_patches" {
  type        = list(string)
  default     = []
  description = "List of additional YAML configuration patches to apply to the Talos machine configuration for control plane nodes."
}

variable "talos_worker_extra_config_patches" {
  type        = list(string)
  default     = []
  description = "List of additional YAML configuration patches to apply to the Talos machine configuration for worker nodes."
}


variable "tailscale" {
  type = object({
    enabled  = optional(bool)
    auth_key = optional(string)
  })
  default = {
    enabled  = false
    auth_key = ""
  }
  description = "The auth key to use for Tailscale."
  validation {
    condition     = var.tailscale.enabled == false || (var.tailscale.enabled == true && var.tailscale.auth_key != "")
    error_message = "If tailscale is enabled, an auth_key must be provided."
  }
}

variable "registries" {
  type = object({
    mirrors = optional(map(object({
      endpoints    = list(string)
      overridePath = optional(bool)
    })))
    config = optional(map(object({
      auth = object({
        username      = optional(string)
        password      = optional(string)
        auth          = optional(string)
        identityToken = optional(string)
      })
    })))
  })
  default     = null
  description = <<EOF
    List of registry mirrors to use.
    Example:
    ```
    registries = {
      mirrors = {
        "docker.io" = {
          endpoints = [
            "http://localhost:5000",
            "https://registry-1.docker.io"
          ]
        }
      }
    }
    ```
    https://docs.siderolabs.com/talos/latest/reference/configuration/v1alpha1/config/#Config.machine.registries
  EOF
}

# Deployments
variable "cilium_version" {
  type        = string
  default     = "1.20.3"
  description = <<EOF
    The version of Cilium to deploy. The default is `1.20.3`.
    Needs to be compatible with the `kubernetes_version`: https://docs.cilium.io/en/stable/network/kubernetes/compatibility/
  EOF
}

variable "cilium_values" {
  type        = list(string)
  default     = null
  description = <<EOF
    The values.yaml file to use for the Cilium Helm chart.
    If null (default), the default values will be used.
    Otherwise, the provided values will be used.
    Example:
    ```
    cilium_values  = [templatefile("cilium/values.yaml", {})]
    ```
  EOF
}

variable "cilium_enable_encryption" {
  type        = bool
  default     = false
  description = "Enable transparent network encryption."
}

variable "cilium_enable_service_monitors" {
  type        = bool
  default     = false
  description = <<EOF
    If true, the service monitors for Prometheus will be enabled.
    Service Monitor requires monitoring.coreos.com/v1 CRDs.
    You can use the deploy_prometheus_operator_crds variable to deploy them.
  EOF
}

variable "deploy_cilium" {
  type        = bool
  default     = true
  description = <<EOF
    If true, Cilium CNI will be deployed via Terraform.

    Set to false after initial bootstrap to hand off management to GitOps tools (e.g., Argo CD).
    After toggling, run `terraform apply` once to remove the Cilium resources from Terraform state.

    Note: This module uses `kubectl_manifest.apply_only = true`, so disabling Cilium in Terraform will not delete it from the cluster.
  EOF
}

variable "deploy_prometheus_operator_crds" {
  type        = bool
  default     = false
  description = <<EOF
    If true, the Prometheus Operator CRDs will be deployed via Terraform.

    Set to false after initial bootstrap to hand off management to GitOps tools (e.g., Argo CD).
    After toggling, run `terraform apply` once to remove the CRDs from Terraform state.

    Note: This module uses `kubectl_manifest.apply_only = true`, so disabling the CRDs in Terraform will not delete them from the cluster.
  EOF
}

variable "prometheus_operator_crds_version" {
  type        = string
  default     = null
  description = "The version of the Prometheus Operator CRDs Helm chart to deploy. If not set, the latest version will be used."
}

variable "deploy_hcloud_ccm" {
  type        = bool
  default     = true
  description = <<EOF
    If true, the Hetzner Cloud Controller Manager will be deployed via Terraform.

    Set to false after initial bootstrap to hand off management to GitOps tools (e.g., Argo CD).
    After toggling, run `terraform apply` once to remove the CCM resources from Terraform state.

    Note: This module uses `kubectl_manifest.apply_only = true`, so disabling the CCM in Terraform will not delete it from the cluster.
  EOF
}

variable "hcloud_ccm_version" {
  type        = string
  default     = null
  description = "The version of the Hetzner Cloud Controller Manager to deploy. If not set, the latest version will be used."
}

variable "disable_talos_coredns" {
  type        = bool
  default     = false
  description = "If true, the CoreDNS delivered by Talos will not be deployed."
}

variable "extraManifests" {
  type        = list(string)
  default     = null
  description = "Additional manifests URL applied during Talos bootstrap."
}
