variable "application_profile_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent application profile this endpoint
    security group is created under (e.g. module.application_profile.id, DN format
    uni/tn-{tenant}/ap-{name}). Wired to the ESG's parent_dn. Required — an
    endpoint security group cannot exist outside an application profile.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+/ap-[^/]+$", var.application_profile_dn))
    error_message = "application_profile_dn must be an application profile DN of the form uni/tn-{tenant}/ap-{name}."
  }
}

variable "endpoint_security_group" {
  description = <<-EOT
    The endpoint security group to manage (resource aci_endpoint_security_group,
    class fvESg, DN uni/tn-{tenant}/ap-{name}/esg-{name}).

    An endpoint security group (ESG) is a VRF-scoped policy construct that groups
    endpoints by selector match rather than by bridge-domain/subnet placement, and
    applies contracts to that group. The minimal call (only `name`) produces the
    safe object: the ESG is excluded from the preferred group (no contract-free
    reachability), intra-ESG isolation is left unenforced (an opt-in posture, not
    a silently-loosened one), and no contract relations are forced.

    object({
      name                    = string                                    # REQUIRED. ESG name; immutable (force-new). 1-64 chars.
      shutdown                = optional(bool, false)                     # Withdraw the ESG configuration from all fabric nodes. Off (active) by default.
      intra_esg_isolation     = optional(string, "unenforced")            # enforced | unenforced. Blocking intra-ESG endpoint communication is opt-in.
      match_criteria          = optional(string, "AtleastOne")            # All | AtleastOne | AtmostOne | None. Provider-label match criteria.
      preferred_group_member  = optional(string, "exclude")               # exclude | include. Kept out of the preferred (contract-free) group by default.
      exception_tag           = optional(string, null)                    # Contract exception tag.
      annotation              = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias              = optional(string, null)                     # Display alias shown in the APIC GUI.
      description             = optional(string, null)                     # Free-form description.
      annotations             = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags                    = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
      relation_to_vrf = optional(object({                                  # Typed relation (fvRsScope) to the VRF this ESG is scoped to, by name. null leaves it unmanaged.
        vrf_name = string
      }), null)
      relation_to_consumed_contracts = optional(list(object({             # Typed relations (fvRsCons) to contracts this ESG consumes, by name.
        contract_name = string
        priority      = optional(string, "unspecified")                  # unspecified | level1..level6 (QoS priority class).
      })), null)
      relation_to_provided_contracts = optional(list(object({             # Typed relations (fvRsProv) to contracts this ESG provides, by name.
        contract_name  = string
        priority       = optional(string, "unspecified")                 # unspecified | level1..level6 (QoS priority class).
        match_criteria = optional(string, "AtleastOne")                  # All | AtleastOne | AtmostOne | None.
      })), null)
      relation_to_imported_contracts = optional(list(object({            # Typed relations (fvRsConsIf) to contract interfaces this ESG consumes, by name.
        imported_contract_name = string
        priority                = optional(string, "unspecified")        # unspecified | level1..level6 (QoS priority class).
      })), null)
      relation_to_contract_masters = optional(list(object({              # Typed relations (fvRsSecInherited) inheriting security config from another EPG/ESG, by target DN.
        target_dn = string
      })), null)
      relation_to_intra_epg_contracts = optional(list(object({           # Typed relations (fvRsIntraEpg) moving the ESG from "allow all within" to a "deny all within, contract-gated" posture, by contract name.
        contract_name = string
      })), null)
    })
  EOT

  type = object({
    name                   = string
    shutdown               = optional(bool, false)
    intra_esg_isolation    = optional(string, "unenforced")
    match_criteria         = optional(string, "AtleastOne")
    preferred_group_member = optional(string, "exclude")
    exception_tag          = optional(string, null)
    annotation             = optional(string, "orchestrator:terraform")
    name_alias             = optional(string, null)
    description            = optional(string, null)
    annotations            = optional(map(string), {})
    tags                   = optional(map(string), {})
    relation_to_vrf = optional(object({
      vrf_name = string
    }), null)
    relation_to_consumed_contracts = optional(list(object({
      contract_name = string
      priority      = optional(string, "unspecified")
    })), null)
    relation_to_provided_contracts = optional(list(object({
      contract_name  = string
      priority       = optional(string, "unspecified")
      match_criteria = optional(string, "AtleastOne")
    })), null)
    relation_to_imported_contracts = optional(list(object({
      imported_contract_name = string
      priority               = optional(string, "unspecified")
    })), null)
    relation_to_contract_masters = optional(list(object({
      target_dn = string
    })), null)
    relation_to_intra_epg_contracts = optional(list(object({
      contract_name = string
    })), null)
  })

  validation {
    condition     = length(var.endpoint_security_group.name) >= 1 && length(var.endpoint_security_group.name) <= 64
    error_message = "endpoint_security_group.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.endpoint_security_group.name))
    error_message = "endpoint_security_group.name may contain only letters, digits, and _ . : - (ACI naming rules)."
  }
  validation {
    condition     = contains(["enforced", "unenforced"], var.endpoint_security_group.intra_esg_isolation)
    error_message = "endpoint_security_group.intra_esg_isolation must be one of: enforced, unenforced."
  }
  validation {
    condition     = contains(["All", "AtleastOne", "AtmostOne", "None"], var.endpoint_security_group.match_criteria)
    error_message = "endpoint_security_group.match_criteria must be one of: All, AtleastOne, AtmostOne, None."
  }
  validation {
    condition     = contains(["exclude", "include"], var.endpoint_security_group.preferred_group_member)
    error_message = "endpoint_security_group.preferred_group_member must be one of: exclude, include."
  }
  validation {
    condition = var.endpoint_security_group.relation_to_consumed_contracts == null || alltrue([
      for c in var.endpoint_security_group.relation_to_consumed_contracts :
      contains(["unspecified", "level1", "level2", "level3", "level4", "level5", "level6"], c.priority)
    ])
    error_message = "relation_to_consumed_contracts[*].priority must be one of: unspecified, level1, level2, level3, level4, level5, level6."
  }
  validation {
    condition = var.endpoint_security_group.relation_to_provided_contracts == null || alltrue([
      for c in var.endpoint_security_group.relation_to_provided_contracts :
      contains(["unspecified", "level1", "level2", "level3", "level4", "level5", "level6"], c.priority)
    ])
    error_message = "relation_to_provided_contracts[*].priority must be one of: unspecified, level1, level2, level3, level4, level5, level6."
  }
  validation {
    condition = var.endpoint_security_group.relation_to_provided_contracts == null || alltrue([
      for c in var.endpoint_security_group.relation_to_provided_contracts :
      contains(["All", "AtleastOne", "AtmostOne", "None"], c.match_criteria)
    ])
    error_message = "relation_to_provided_contracts[*].match_criteria must be one of: All, AtleastOne, AtmostOne, None."
  }
  validation {
    condition = var.endpoint_security_group.relation_to_imported_contracts == null || alltrue([
      for c in var.endpoint_security_group.relation_to_imported_contracts :
      contains(["unspecified", "level1", "level2", "level3", "level4", "level5", "level6"], c.priority)
    ])
    error_message = "relation_to_imported_contracts[*].priority must be one of: unspecified, level1, level2, level3, level4, level5, level6."
  }
}

variable "selectors" {
  description = <<-EOT
    Endpoint selectors under this ESG (resource aci_endpoint_security_group_selector,
    class fvEPSelector), as a map keyed by a stable natural key (e.g. a short label
    for the match expression). Selectors classify endpoints into the ESG by an
    IP/tag match expression (e.g. `ip=='10.10.10.0/24'`). Empty (the default)
    creates no endpoint selectors.

    map(object({
      match_expression = string                                     # REQUIRED. Match expression, e.g. "ip=='10.10.10.0/24'".
      name             = optional(string, null)                     # Selector object name; provider-computed from the expression when omitted.
      description      = optional(string, null)
      name_alias       = optional(string, null)
      annotation       = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    match_expression = string
    name             = optional(string, null)
    description      = optional(string, null)
    name_alias       = optional(string, null)
    annotation       = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "epg_selectors" {
  description = <<-EOT
    EPG selectors under this ESG (resource aci_endpoint_security_group_epg_selector,
    class fvEPgSelector), as a map keyed by a stable natural key. An EPG selector
    pulls every endpoint of a referenced application EPG into the ESG by the EPG's
    DN. Empty (the default) creates no EPG selectors.

    map(object({
      match_epg_dn = string                                     # REQUIRED. DN of the application EPG to select, e.g. uni/tn-{t}/ap-{a}/epg-{e}.
      name         = optional(string, null)                     # Selector object name; provider-computed when omitted.
      description  = optional(string, null)
      name_alias   = optional(string, null)
      annotation   = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    match_epg_dn = string
    name         = optional(string, null)
    description  = optional(string, null)
    name_alias   = optional(string, null)
    annotation   = optional(string, "orchestrator:terraform")
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, s in var.epg_selectors : can(regex("^uni/tn-[^/]+/ap-[^/]+/epg-[^/]+$", s.match_epg_dn))
    ])
    error_message = "Every epg_selectors[*].match_epg_dn must be an application EPG DN of the form uni/tn-{tenant}/ap-{app}/epg-{epg}."
  }
}

variable "tag_selectors" {
  description = <<-EOT
    Tag selectors under this ESG (resource aci_endpoint_security_group_tag_selector,
    class fvTagSelector), as a map keyed by a stable natural key. A tag selector
    pulls endpoints into the ESG by matching a key/value tag pair. Empty (the
    default) creates no tag selectors.

    map(object({
      match_key      = string                                    # REQUIRED. Tag key to match.
      match_value    = string                                    # REQUIRED. Tag value to match.
      value_operator = optional(string, "equals")                # contains | equals | regex.
      name           = optional(string, null)                    # Selector object name; provider-computed when omitted.
      description    = optional(string, null)
      name_alias     = optional(string, null)
      annotation     = optional(string, "orchestrator:terraform")
    }))
  EOT

  type = map(object({
    match_key      = string
    match_value    = string
    value_operator = optional(string, "equals")
    name           = optional(string, null)
    description    = optional(string, null)
    name_alias     = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, s in var.tag_selectors : contains(["contains", "equals", "regex"], s.value_operator)
    ])
    error_message = "Every tag_selectors[*].value_operator must be one of: contains, equals, regex."
  }
}
