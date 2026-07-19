# ── Keystone: the endpoint security group ───────────────────────────────────────
# The endpoint security group (fvESg) is a VRF-scoped construct that groups
# endpoints by selector match and applies contracts to that group; its id is the
# Distinguished Name uni/tn-{tenant}/ap-{app}/esg-{name}. `name` is immutable — a
# change forces a new ESG. The parent application profile is referenced through
# parent_dn (the current attribute exposed by the live provider schema for this
# resource).
resource "aci_endpoint_security_group" "this" {
  parent_dn = var.application_profile_dn
  name      = var.endpoint_security_group.name

  # Posture knobs. admin_state is a yes/no string in the provider; surfaced here as
  # a bool for ergonomics and rendered on write.
  admin_state            = var.endpoint_security_group.shutdown ? "yes" : "no"
  intra_esg_isolation    = var.endpoint_security_group.intra_esg_isolation
  match_criteria         = var.endpoint_security_group.match_criteria
  preferred_group_member = var.endpoint_security_group.preferred_group_member
  exception_tag          = var.endpoint_security_group.exception_tag

  # Metadata tail.
  annotation  = var.endpoint_security_group.annotation
  name_alias  = var.endpoint_security_group.name_alias
  description = var.endpoint_security_group.description

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left null
  # when empty so the module never fights provider-computed state.
  annotations = length(var.endpoint_security_group.annotations) > 0 ? [
    for k, v in var.endpoint_security_group.annotations : { key = k, value = v }
  ] : null
  tags = length(var.endpoint_security_group.tags) > 0 ? [
    for k, v in var.endpoint_security_group.tags : { key = k, value = v }
  ] : null

  # Typed relations (migrated resource shape). Null leaves each relation unmanaged.
  relation_to_vrf = var.endpoint_security_group.relation_to_vrf == null ? null : {
    vrf_name = var.endpoint_security_group.relation_to_vrf.vrf_name
  }
  relation_to_consumed_contracts = var.endpoint_security_group.relation_to_consumed_contracts == null ? null : [
    for c in var.endpoint_security_group.relation_to_consumed_contracts : {
      contract_name = c.contract_name
      priority      = c.priority
    }
  ]
  relation_to_provided_contracts = var.endpoint_security_group.relation_to_provided_contracts == null ? null : [
    for c in var.endpoint_security_group.relation_to_provided_contracts : {
      contract_name  = c.contract_name
      priority       = c.priority
      match_criteria = c.match_criteria
    }
  ]
  relation_to_imported_contracts = var.endpoint_security_group.relation_to_imported_contracts == null ? null : [
    for c in var.endpoint_security_group.relation_to_imported_contracts : {
      imported_contract_name = c.imported_contract_name
      priority               = c.priority
    }
  ]
  relation_to_contract_masters = var.endpoint_security_group.relation_to_contract_masters == null ? null : [
    for c in var.endpoint_security_group.relation_to_contract_masters : {
      target_dn = c.target_dn
    }
  ]
  relation_to_intra_epg_contracts = var.endpoint_security_group.relation_to_intra_epg_contracts == null ? null : [
    for c in var.endpoint_security_group.relation_to_intra_epg_contracts : {
      contract_name = c.contract_name
    }
  ]
}

# ── Children: endpoint selectors ─────────────────────────────────────────────────
# One aci_endpoint_security_group_selector (fvEPSelector) per entry, iterated with
# for_each over a keyed map so inserts/removals never churn the whole set. Each
# selector classifies endpoints into the ESG by an IP/tag match expression.
resource "aci_endpoint_security_group_selector" "this" {
  for_each = var.selectors

  endpoint_security_group_dn = aci_endpoint_security_group.this.id
  match_expression           = each.value.match_expression
  name                       = each.value.name
  description                = each.value.description
  name_alias                 = each.value.name_alias
  annotation                 = each.value.annotation
}

# ── Children: EPG selectors ───────────────────────────────────────────────────────
# One aci_endpoint_security_group_epg_selector (fvEPgSelector) per entry, pulling
# every endpoint of a referenced application EPG into the ESG by DN.
resource "aci_endpoint_security_group_epg_selector" "this" {
  for_each = var.epg_selectors

  endpoint_security_group_dn = aci_endpoint_security_group.this.id
  match_epg_dn               = each.value.match_epg_dn
  name                       = each.value.name
  description                = each.value.description
  name_alias                 = each.value.name_alias
  annotation                 = each.value.annotation
}

# ── Children: tag selectors ────────────────────────────────────────────────────────
# One aci_endpoint_security_group_tag_selector (fvTagSelector) per entry, pulling
# endpoints into the ESG by matching a key/value tag pair.
resource "aci_endpoint_security_group_tag_selector" "this" {
  for_each = var.tag_selectors

  endpoint_security_group_dn = aci_endpoint_security_group.this.id
  match_key                  = each.value.match_key
  match_value                = each.value.match_value
  value_operator             = each.value.value_operator
  name                       = each.value.name
  description                = each.value.description
  name_alias                 = each.value.name_alias
  annotation                 = each.value.annotation
}
