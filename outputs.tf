output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the endpoint security group —
    uni/tn-{tenant}/ap-{app}/esg-{name}. This is the primary cross-module
    reference: pass it as endpoint_security_group_dn to any binding that targets
    this ESG (e.g. static endpoint associations authored from another module).
  EOT
  value       = aci_endpoint_security_group.this.id
}

output "name" {
  description = "The endpoint security group name (fvESg.name)."
  value       = aci_endpoint_security_group.this.name
}

output "scope" {
  description = "The scope ID (L3-VNI) of the endpoint security group (fvESg.scope, provider-computed)."
  value       = aci_endpoint_security_group.this.scope
}

output "pc_tag" {
  description = "The classification tag used for policy enforcement and zoning (fvESg.pcTag, provider-computed)."
  value       = aci_endpoint_security_group.this.pc_tag
}

output "selector_dns" {
  description = "Map of selector key => selector DN (fvEPSelector) for every managed endpoint selector."
  value       = { for k, s in aci_endpoint_security_group_selector.this : k => s.id }
}

output "epg_selector_dns" {
  description = "Map of selector key => selector DN (fvEPgSelector) for every managed EPG selector."
  value       = { for k, s in aci_endpoint_security_group_epg_selector.this : k => s.id }
}

output "tag_selector_dns" {
  description = "Map of selector key => selector DN (fvTagSelector) for every managed tag selector."
  value       = { for k, s in aci_endpoint_security_group_tag_selector.this : k => s.id }
}
