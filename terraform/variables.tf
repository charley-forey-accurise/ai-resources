# Inputs. One tfvars file per environment (env/dev.tfvars, env/qa.tfvars, ...) so
# every environment is the same code with different values — this is what keeps
# dev/qa/uat/prd as mirrors with no drift.

variable "subscription_id" {
  type        = string
  description = "Target subscription for this solution (connect / syncify / insight)."
}

variable "solution" {
  type        = string
  description = "Solution prefix: con | syn | ins."
  default     = "con"
  validation {
    condition     = contains(["con", "syn", "ins"], var.solution)
    error_message = "solution must be con, syn, or ins."
  }
}

variable "env" {
  type        = string
  description = "Environment: dev | qa | uat | prd."
  validation {
    condition     = contains(["dev", "qa", "uat", "prd"], var.env)
    error_message = "env must be dev, qa, uat, or prd."
  }
}

variable "location" {
  type    = string
  default = "eastus2"
}

variable "region_short" {
  type    = string
  default = "e2"
}

variable "vnet_cidr" {
  type    = string
  default = "10.20.0.0/16" # dev; qa/uat/prd shift the 2nd octet — see doc 09
}

variable "subnet_cidrs" {
  type = map(string)
  default = {
    ingress = "10.20.1.0/24" # App Gateway + WAF
    app     = "10.20.2.0/24" # VM (api + worker)
    data    = "10.20.3.0/24" # Postgres 16 + pgvector (delegated)
    pe      = "10.20.4.0/24" # private endpoints
  }
}

variable "vm_size" {
  type        = string
  description = "ARM64 SKU — diagram specifies arm64. VERIFY availability+quota in E2."
  default     = "Standard_D4pds_v5" # Ampere ARM; NOT B4as_v2 (that's AMD x86)
}

variable "admin_username" {
  type    = string
  default = "azureadmin"
}

variable "cost_center" {
  type        = string
  description = "syncify | connect | insight"
  default     = "connect"
}

variable "owner" {
  type    = string
  default = "charley.forey@accurise.com"
}
