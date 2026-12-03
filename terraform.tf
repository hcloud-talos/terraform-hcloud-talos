terraform {
  required_version = ">=1.10.0"

  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = ">= 1.70.2"
    }

    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.12.0"
    }

    http = {
      source  = "hashicorp/http"
      version = ">= 3.6.3"
    }

    helm = {
      source  = "hashicorp/helm"
      version = ">= 3.3.0"
    }

    kubectl = {
      source  = "alekc/kubectl"
      version = ">= 3.0.3"
    }

    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.4.2"
    }
  }
}

provider "hcloud" {
  token         = var.hcloud_token
  poll_interval = var.hcloud_poll_interval
  poll_function = var.hcloud_poll_function
}

provider "kubernetes" {
  host                   = local.kubeconfig_data.host
  cluster_ca_certificate = local.kubeconfig_data.cluster_ca_certificate
  client_certificate     = local.kubeconfig_data.client_certificate
  client_key             = local.kubeconfig_data.client_key
}

provider "helm" {
  kubernetes = {
    host                   = local.kubeconfig_data.host
    client_certificate     = local.kubeconfig_data.client_certificate
    client_key             = local.kubeconfig_data.client_key
    cluster_ca_certificate = local.kubeconfig_data.cluster_ca_certificate
  }
}

provider "kubectl" {
  host                   = local.kubeconfig_data.host
  client_certificate     = local.kubeconfig_data.client_certificate
  client_key             = local.kubeconfig_data.client_key
  cluster_ca_certificate = local.kubeconfig_data.cluster_ca_certificate
  load_config_file       = false
  lazy_load              = true
  apply_retry_count      = 3
}
