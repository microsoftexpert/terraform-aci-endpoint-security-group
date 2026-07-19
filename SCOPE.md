# SCOPE.md — terraform-aci-endpoint-security-group

## Design intent

Manage a Cisco ACI **endpoint security group (ESG)** together with the selector objects that classify
endpoints into it, as one coherent unit. The ESG (`aci_endpoint_security_group`, class `fvESg`, DN
`uni/tn-{tenant}/ap-{app}/esg-{name}`) is a VRF-scoped grouping construct that classifies endpoints by
selector match rather than by bridge-domain/subnet placement, and applies contracts to that group. Its
three selector types — endpoint selector, EPG selector, and tag selector — are meaningless on their own and
belong to the ESG, so they live here. The parent application profile, the VRF the ESG is scoped to, and any
referenced contracts/EPGs/security-inheritance targets are owned by their own modules and consumed by
reference.

## In scope

- `aci_endpoint_security_group.this` — the ESG (single keystone), including its posture knobs
  (`admin_state`, `intra_esg_isolation`, `match_criteria`, `preferred_group_member`, `exception_tag`), the
  metadata tail, the `annotations` / `tags` key-value lists, and the typed relations `relation_to_vrf`,
  `relation_to_consumed_contracts`, `relation_to_provided_contracts`, `relation_to_imported_contracts`,
  `relation_to_contract_masters`, and `relation_to_intra_epg_contracts`.
- `aci_endpoint_security_group_selector.this` — endpoint (IP/tag match-expression) selectors, created with
  `for_each` over a typed `selectors` map keyed by a stable natural key.
- `aci_endpoint_security_group_epg_selector.this` — EPG selectors, created with `for_each` over a typed
  `epg_selectors` map keyed by a stable natural key.
- `aci_endpoint_security_group_tag_selector.this` — tag (key/value) selectors, created with `for_each`
  over a typed `tag_selectors` map keyed by a stable natural key.

## Out of scope / consumed by DN

- The parent application profile (`application_profile_dn`) — owned by `terraform-aci-application-profile`,
  consumed as the ESG's `parent_dn`.
- The VRF referenced by `relation_to_vrf` — owned by `terraform-aci-vrf` and consumed **by name** within the
  tenant.
- Contracts referenced by `relation_to_consumed_contracts` / `relation_to_provided_contracts` /
  `relation_to_imported_contracts` / `relation_to_intra_epg_contracts` — owned by `terraform-aci-contract` and
  consumed **by name**.
- EPGs referenced by an EPG selector's `match_epg_dn`, and any EPG/ESG referenced by
  `relation_to_contract_masters`'s `target_dn` — owned by their own modules and consumed **by DN**.
- Classic flat relation attributes the live provider schema still exposes on `fvESg`
  (`relation_fv_rs_cons`, `relation_fv_rs_cons_if`, `relation_fv_rs_prov`, `relation_fv_rs_cust_qos_pol`,
  `relation_fv_rs_intra_epg`, `relation_fv_rs_prot_by`, `relation_fv_rs_scope`,
  `relation_fv_rs_sec_inherited`) and the deprecated `match_t` / `pc_enf_pref` / `pref_gr_memb` aliases —
  intentionally left unmanaged in favor of the migrated typed `relation_to_*` attributes and their current
  (non-deprecated) counterparts.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `application_profile_dn` | string (DN) | terraform-aci-application-profile |
| `endpoint_security_group` | object({...}) | caller (name + posture knobs + metadata + typed relations) |
| `selectors` | map(object({...})) | caller |
| `epg_selectors` | map(object({...})) | caller (each `match_epg_dn` sourced from an application-epg module's `id`) |
| `tag_selectors` | map(object({...})) | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-security** write privilege) scoped to the tenant's
  security domain, to create/modify the ESG and its selectors.
- **Read** on the VRF, contracts, and EPGs referenced by the typed relations and by EPG selectors.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- The parent application profile exists.
- The VRF referenced by `relation_to_vrf` exists (or is created in the same apply) so the provider's DN
  validation passes; any referenced contracts, contract interfaces, and EPGs exist.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | ESG DN (`uni/tn-{tenant}/ap-{app}/esg-{name}`) | bindings that target this ESG by DN; audits |
| `name` | ESG name | composition / audit |
| `scope` | Scope ID (L3-VNI), provider-computed | audits / troubleshooting |
| `pc_tag` | Classification (policy) tag, provider-computed | audits / troubleshooting |
| `selector_dns` | Map of endpoint-selector key → selector DN | audits / downstream reference |
| `epg_selector_dns` | Map of EPG-selector key → selector DN | audits / downstream reference |
| `tag_selector_dns` | Map of tag-selector key → selector DN | audits / downstream reference |

## Provider gotchas

- `name` is immutable (force-new) — a rename replaces the ESG and every selector under it.
- The parent is wired through `parent_dn`; the live provider schema for this resource exposes no
  `tenant_dn` attribute at all — `parent_dn` (the application profile's DN) is the only, current way to
  scope the ESG.
- `aci_endpoint_security_group` is a migrated (plugin-framework) resource: `annotations` / `tags` and every
  `relation_to_*` are typed nested attributes (assigned with `=`, not HCL blocks). The provider retains
  classic flat `relation_fv_rs_*` attributes and deprecated aliases (`match_t` for `match_criteria`,
  `pc_enf_pref` for `intra_esg_isolation`, `pref_gr_memb` for `preferred_group_member`) from before
  migration; this module uses only the current, non-deprecated attributes.
- `admin_state` is a `yes`/`no` string in the provider; the module surfaces it as the bool `shutdown` and
  renders it.
- The three selector resources (`aci_endpoint_security_group_selector`,
  `aci_endpoint_security_group_epg_selector`, `aci_endpoint_security_group_tag_selector`) each require
  `endpoint_security_group_dn` and compose their own DN from their match criteria — deleting and
  re-adding a selector with the same match criteria is idempotent, but changing the match criteria on an
  existing map key replaces that selector.
- `validate_relation_dn` (provider default `true`) fails apply if a referenced VRF/contract/EPG DN is
  absent — fix the missing object rather than disabling validation.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_endpoint_security_group.this` and
  each selector type is a separate `for_each` map keyed by a stable natural key (never `count`), so
  inserting a selector never churns the set.
- Per this suite's secure-by-default convention, the minimal call keeps the ESG out of the preferred
  (contract-free) group (`preferred_group_member = "exclude"`), leaves intra-ESG isolation unenforced as
  an explicit opt-in rather than a default posture, and forces no contract relations.
- Per this suite's type-is-the-contract convention, every closed enum (`intra_esg_isolation`,
  `match_criteria`, `preferred_group_member`, contract `priority`, tag-selector `value_operator`) is
  validated at plan time against values confirmed on the live provider schema, and `annotations` / `tags`
  are accepted as `{key = value}` maps and converted to the provider's list shape.
- Per this suite's identity convention, the ESG `id` (its DN) is emitted first, followed by `name`, the
  provider-computed `scope` / `pc_tag`, and then the three selector DN maps, for downstream wiring.
- Per this suite's migrated-vs-classic convention, the module models only the current, non-deprecated
  attributes and typed `relation_to_*` shapes and leaves the classic flat `relation_fv_rs_*` attributes and
  deprecated aliases to the provider.
