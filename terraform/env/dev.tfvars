# Connect · dev. Apply with:
#   terraform apply -var-file=env/dev.tfvars
# Do NOT put the subscription_id secret-style value in git history if the sub is
# sensitive — pass via TF_VAR_subscription_id in the pipeline instead.

subscription_id = "REPLACE-with-connect-subscription-guid"
solution        = "con"
env             = "dev"
location        = "eastus2"
region_short    = "e2"

vnet_cidr = "10.20.0.0/16"
subnet_cidrs = {
  ingress = "10.20.1.0/24"
  app     = "10.20.2.0/24"
  data    = "10.20.3.0/24"
  pe      = "10.20.4.0/24"
}

vm_size     = "Standard_D4pds_v5" # arm64 — verify in E2
cost_center = "connect"
owner       = "charley.forey@accurise.com"
