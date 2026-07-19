# 💙 Cisco ACI **Endpoint Security Group** Terraform Module

> Manage a Cisco ACI **endpoint security group (ESG)** — a VRF-scoped endpoint-classification and contract-enforcement construct (class `fvESg`, DN `uni/tn-{tenant}/ap-{app}/esg-{name}`) together with its endpoint, EPG, and tag selectors — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-4-2E7D32)

## 🧩 Overview

This module manages an ACI endpoint security group and its selector objects as one coherent, secure-by-default unit:

- 🛡️ **The endpoint security group** (`aci_endpoint_security_group.this`) — a VRF-scoped construct that classifies endpoints by selector match rather than by bridge-domain/subnet placement, and applies contracts to that group. Addressed by the Distinguished Name `uni/tn-{tenant}/ap-{app}/esg-{name}`.
- 🎯 **Endpoint selectors** (`aci_endpoint_security_group_selector`) — classify endpoints into the ESG by an IP/tag match expression (e.g. `ip=='10.10.10.0/24'`).
- 🧩 **EPG selectors** (`aci_endpoint_security_group_epg_selector`) — pull every endpoint of a referenced application EPG into the ESG by DN.
- 🏷️ **Tag selectors** (`aci_endpoint_security_group_tag_selector`) — classify endpoints into the ESG by matching a key/value tag pair, with a configurable comparison operator.
- 🔗 **Typed contract and VRF relations** — `relation_to_vrf`, `relation_to_consumed_contracts`, `relation_to_provided_contracts`, `relation_to_imported_contracts`, `relation_to_contract_masters`, and `relation_to_intra_epg_contracts`, all wired from typed inputs.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, `description`, plus the `annotations` / `tags` key-value lists.

> 💡 **Why it matters:** an ESG decouples security policy from network topology — endpoints are grouped by selector match, not by which bridge domain or subnet they happen to sit in, so contract enforcement can follow workload identity rather than IP placement. Keeping the ESG, its selectors, and its contract relations in one module means a security boundary is authored, reviewed, and versioned as a single atomic unit.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  tenant["terraform-aci-tenant"]:::sib
  ap["terraform-aci-application-profile"]:::sib
  esg["terraform-aci-endpoint-security-group (this module)"]:::this
  fv["aci_endpoint_security_group - class fvESg - DN uni/tn-{tenant}/ap-{app}/esg-{name}"]:::keystone
  vrf["terraform-aci-vrf"]:::sib
  epg["terraform-aci-application-epg"]:::sib
  ct["terraform-aci-contract"]:::sib

  apic -->|"provider configured by caller"| esg
  tenant -->|"tenant_dn"| ap
  ap -->|"application_profile_dn"| esg
  esg -->|"manages"| fv
  vrf -->|"relation_to_vrf (by name)"| esg
  ct -->|"relation_to_*_contracts (by name)"| esg
  epg -->|"match_epg_dn / target_dn (by DN)"| esg

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The ESG sits under an application profile, not directly under the tenant — its parent DN is `application_profile_dn`. It is scoped to a VRF (via `relation_to_vrf`) and, like an EPG, consumes and provides contracts by name. EPG selectors and contract-master relations reference sibling application EPGs by DN. It emits an `id` (its own DN) that bindings authored elsewhere can target.

## 🧬 What this module builds

```mermaid
graph TD
  pdn["application_profile_dn (required)"]:::in
  esgv["endpoint_security_group (name, posture knobs)"]:::in
  meta["annotation / name_alias / description / annotations / tags"]:::in
  rel["relation_to_vrf / relation_to_*_contracts / relation_to_contract_masters / relation_to_intra_epg_contracts"]:::in
  sel["selectors (map)"]:::in
  epgsel["epg_selectors (map)"]:::in
  tagsel["tag_selectors (map)"]:::in

  this["aci_endpoint_security_group.this (keystone, fvESg)"]:::this
  s1["aci_endpoint_security_group_selector.this[k] (fvEPSelector)"]:::this
  s2["aci_endpoint_security_group_epg_selector.this[k] (fvEPgSelector)"]:::this
  s3["aci_endpoint_security_group_tag_selector.this[k] (fvTagSelector)"]:::this

  oid["output: id (DN)"]:::out
  osel["output: selector_dns / epg_selector_dns / tag_selector_dns"]:::out

  pdn --> this
  esgv --> this
  meta --> this
  rel --> this
  this --> oid
  sel --> s1
  epgsel --> s2
  tagsel --> s3
  this --> s1
  this --> s2
  this --> s3
  s1 --> osel
  s2 --> osel
  s3 --> osel

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_endpoint_security_group` | `this` | 1 (keystone) | The ESG (`fvESg`). |
| `aci_endpoint_security_group_selector` | `this` | `for_each` over `selectors` | Endpoint (IP/tag match-expression) selectors (`fvEPSelector`). |
| `aci_endpoint_security_group_epg_selector` | `this` | `for_each` over `epg_selectors` | EPG selectors (`fvEPgSelector`). |
| `aci_endpoint_security_group_tag_selector` | `this` | `for_each` over `tag_selectors` | Tag (key/value) selectors (`fvTagSelector`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | `application_profile_dn` — the ESG is created under an application profile, not directly under the tenant. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`endpoint_security_group.name` is immutable.** Changing it forces replacement — a brand-new ESG, and every selector under it goes with it.
- ℹ️ **`aci_endpoint_security_group` is a migrated (plugin-framework) resource.** `annotations`, `tags`, and every `relation_to_*` are typed nested attributes, assigned with `=`, not HCL `block {}` stanzas.
- ⚠️ **No `tenant_dn` attribute exists on this resource at all.** Unlike some ACI resources that carry a deprecated `tenant_dn` alongside the current `parent_dn`, the live schema for `aci_endpoint_security_group` exposes only `parent_dn` — the DN of the parent **application profile**. Use `application_profile_dn`, never a tenant DN, as the parent input.
- ⚠️ **Three deprecated aliases exist and are intentionally unused.** `match_t` duplicates `match_criteria`, `pc_enf_pref` duplicates `intra_esg_isolation`, and `pref_gr_memb` duplicates `preferred_group_member` (the provider emits a deprecation warning on the latter and will remove it in a future major version). This module writes only the current, non-deprecated attribute names.
- ℹ️ **Classic flat relations are retained but unused here.** The provider still exposes `relation_fv_rs_cons`, `relation_fv_rs_cons_if`, `relation_fv_rs_prov` (as classic SDKv2-style blocks) plus flat single/set-string attributes (`relation_fv_rs_cust_qos_pol`, `relation_fv_rs_intra_epg`, `relation_fv_rs_prot_by`, `relation_fv_rs_scope`, `relation_fv_rs_sec_inherited`) from before migration; this module uses the migrated typed `relation_to_*` attributes exclusively and leaves the classic attributes to the provider.
- ⚠️ **`admin_state` is a `yes`/`no` string** in the provider; this module surfaces it as the bool `shutdown` (`true` = withdrawn from the fabric) and renders it.
- ℹ️ **Enum values were confirmed against the live provider schema**, not guessed: `intra_esg_isolation` (`enforced` | `unenforced`), `match_criteria` (`All` | `AtleastOne` | `AtmostOne` | `None`), `preferred_group_member` (`exclude` | `include`), contract-relation `priority` (`unspecified` | `level1`…`level6`), and tag-selector `value_operator` (`contains` | `equals` | `regex`).
- ℹ️ **Selector resources compose their own DN from their match criteria.** Changing `match_expression`, `match_epg_dn`, or `match_key`/`match_value` on an existing map key replaces that selector rather than updating it in place.

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-security** write privilege) scoped to the tenant's security domain, to create/modify the ESG and its selectors.
- **Read** on the VRF, contracts, and EPGs referenced by the typed relations and by EPG selectors.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- The parent application profile exists.
- If you set `relation_to_vrf`, the referenced VRF must exist (or be created in the same configuration) so the provider's DN validation passes; likewise for any contracts, contract interfaces, and EPGs referenced by the other typed relations or by EPG selectors.

## 📁 Module Structure

```
terraform-aci-endpoint-security-group/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # application_profile_dn + the ESG object + selectors/epg_selectors/tag_selectors maps
├── main.tf          # aci_endpoint_security_group.this (keystone) + three for_each selector resources
├── outputs.tf        # id (the DN) first, then name/scope/pc_tag, then the three selector DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "esg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"

  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
  }

  selectors = {
    "pci-subnet" = { match_expression = "ip=='10.20.30.0/24'" }
  }
}

output "esg_dn" {
  value = module.esg.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `application_profile_dn` | string (DN) | `terraform-aci-application-profile` |
| `endpoint_security_group` | `object({...})` | caller (name + posture knobs + metadata + typed relations) |
| `selectors` | `map(object({...}))` | caller |
| `epg_selectors` | `map(object({...}))` | caller (each `match_epg_dn` sourced from an application-epg module's `id`) |
| `tag_selectors` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | ESG DN (`uni/tn-{tenant}/ap-{app}/esg-{name}`) — primary reference | bindings that target this ESG by DN; audits |
| `name` | ESG name | composition / audit |
| `scope` | Scope ID (L3-VNI), provider-computed | audits / troubleshooting |
| `pc_tag` | Classification (policy) tag, provider-computed | audits / troubleshooting |
| `selector_dns` | Map of endpoint-selector key → selector DN | audits / downstream reference |
| `epg_selector_dns` | Map of EPG-selector key → selector DN | audits / downstream reference |
| `tag_selector_dns` | Map of tag-selector key → selector DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — an ESG with secure defaults</strong></summary>

```hcl
module "esg" {
  source                  = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn  = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
  }
}
```

> 💡 The minimal call creates only the ESG. It is excluded from the preferred group (`preferred_group_member = "exclude"`), intra-ESG isolation is left unenforced (opt-in, not silently loosened), and no contract relations or selectors are created.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name        = "pci-workloads"
    name_alias  = "PCI Workloads"
    description = "PCI-scoped workloads classified by selector, not subnet"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · Scoping the ESG to a VRF</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_vrf = {
      vrf_name = "core-vrf"
    }
  }
}
```

> ⚠️ The referenced VRF must exist (or be created in the same apply). With the provider's `validate_relation_dn` default of `true`, a dangling relation fails at apply.
</details>

<details><summary><strong>4 · An endpoint selector by IP match expression</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
  }

  selectors = {
    "pci-subnet" = {
      match_expression = "ip=='10.20.30.0/24'"
    }
  }
}
```

> ℹ️ `selectors` is keyed by a stable natural key you choose — the key does not need to match the provider-generated selector name.
</details>

<details><summary><strong>5 · Multiple endpoint selectors from one map</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = { name = "pci-workloads" }

  selectors = {
    "pci-subnet-a" = { match_expression = "ip=='10.20.30.0/24'" }
    "pci-subnet-b" = { match_expression = "ip=='10.20.31.0/24'" }
  }
}
```

> 💡 Each map entry becomes its own `aci_endpoint_security_group_selector` resource — inserting or removing an entry never churns the others.
</details>

<details><summary><strong>6 · An EPG selector — pulling an EPG's endpoints in</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = { name = "pci-workloads" }

  epg_selectors = {
    "legacy-pci-epg" = {
      match_epg_dn = module.pci_epg.id
    }
  }
}
```

> ℹ️ An EPG selector migrates every endpoint of the referenced EPG into ESG-based policy without moving the endpoint's bridge domain/subnet — useful when transitioning an existing EPG's workloads to ESG-scoped contracts.
</details>

<details><summary><strong>7 · A tag selector with a comparison operator</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = { name = "pci-workloads" }

  tag_selectors = {
    "env-prod" = {
      match_key      = "environment"
      match_value    = "prod"
      value_operator = "equals"
    }
  }
}
```

> ℹ️ `value_operator` defaults to `equals`; set it to `contains` or `regex` for substring or pattern matching against the tag value.
</details>

<details><summary><strong>8 · A consumed-contract relation</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_consumed_contracts = [
      { contract_name = "shared-svcs", priority = "level3" }
    ]
  }
}
```

> ⚠️ The referenced contract must exist (or be created in the same apply). `priority` maps to the ACI QoS priority class and defaults to `unspecified`.
</details>

<details><summary><strong>9 · A provided-contract relation with match criteria</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_provided_contracts = [
      { contract_name = "web-to-pci", match_criteria = "AtleastOne" }
    ]
  }
}
```

> ℹ️ `match_criteria` on a provided-contract relation controls how the provider label match is evaluated for that specific contract binding, independent of the ESG-level `match_criteria`.
</details>

<details><summary><strong>10 · An imported-contract (contract-interface) relation</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_imported_contracts = [
      { imported_contract_name = "shared-contract-interface" }
    ]
  }
}
```

> ℹ️ `relation_to_imported_contracts` binds the ESG as a consumer of a **contract interface** exported from another tenant, distinct from an in-tenant contract consumed via `relation_to_consumed_contracts`.
</details>

<details><summary><strong>11 · Inheriting security config via contract masters</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_contract_masters = [
      { target_dn = module.baseline_epg.id }
    ]
  }
}
```

> 💡 `relation_to_contract_masters` lets this ESG inherit the contract set already applied to another EPG/ESG (its "master"), avoiding duplicated contract wiring across related groups.
</details>

<details><summary><strong>12 · An intra-EPG contract relation (deny-all-within posture)</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name                = "pci-workloads"
    intra_esg_isolation = "enforced"
    relation_to_intra_epg_contracts = [
      { contract_name = "intra-pci-allowed" }
    ]
  }
}
```

> 🔒 Setting `intra_esg_isolation = "enforced"` moves the ESG from "allow all within" to "deny all within, contract-gated" — pair it with `relation_to_intra_epg_contracts` so endpoints within the ESG that still need to talk to each other have an explicit contract permitting it.
</details>

<details><summary><strong>13 · Withdrawing the ESG configuration (shutdown)</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name     = "pci-workloads"
    shutdown = true
  }
}
```

> ⚠️ `shutdown = true` withdraws the ESG configuration from every node in the fabric (renders `admin_state = "yes"`) without deleting the object — useful for a controlled, reversible maintenance window.
</details>

<details><summary><strong>14 · Including the ESG in the preferred group (documented opt-out)</strong></summary>

```hcl
module "esg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn = module.application_profile.id

  endpoint_security_group = {
    name                    = "trusted-infra-services"
    preferred_group_member  = "include"
  }
}
```

> 🔒 Members of the preferred group communicate **without contracts**. This module defaults `preferred_group_member` to `exclude`; setting it to `include` is a deliberate, explicit widening of reachability — document the business justification alongside the change.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → VRF → application profile → ESG (+ selectors) → contract</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

# 2) A VRF in the tenant — the ESG's scope.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

# 3) An application profile — the ESG's direct parent.
module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "payments" }
}

# 4) A contract the ESG will provide.
module "contract" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-contract.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  contract  = { name = "web-to-pci" }
}

# 5) The ESG — scoped to the VRF, providing the contract, classified by selector.
module "esg" {
  source                  = "git::https://github.com/microsoftexpert/terraform-aci-endpoint-security-group.git?ref=v1.0.0"
  application_profile_dn  = module.ap.id

  endpoint_security_group = {
    name = "pci-workloads"
    relation_to_vrf                = { vrf_name = "core-vrf" }
    relation_to_provided_contracts = [{ contract_name = "web-to-pci" }]
  }

  selectors = {
    "pci-subnet" = { match_expression = "ip=='10.20.30.0/24'" }
  }
}

output "esg_dn" { value = module.esg.id }
```

> 🏗️ One tenant in; a VRF-scoped endpoint security group with a live contract binding and endpoint selector out. Each sibling module's `id` becomes the next module's parent-DN or by-name relation input, all the way down to the ESG.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `application_profile_dn` | `string` | ✅ | — | DN of the parent application profile. |
| `endpoint_security_group` | `object({...})` | ✅ | — | The ESG: `name` (required, immutable) plus posture knobs, metadata tail, and typed relations. |
| `selectors` | `map(object({...}))` | ➖ | `{}` | Endpoint (IP/tag match-expression) selectors. |
| `epg_selectors` | `map(object({...}))` | ➖ | `{}` | EPG selectors. |
| `tag_selectors` | `map(object({...}))` | ➖ | `{}` | Tag (key/value) selectors. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "application_profile_dn" {
  type = string # REQUIRED. DN of the form uni/tn-{tenant}/ap-{app}
}

variable "endpoint_security_group" {
  type = object({
    name                   = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    shutdown                = optional(bool, false)                     # admin_state ("yes"/"no")
    intra_esg_isolation     = optional(string, "unenforced")            # enforced | unenforced
    match_criteria          = optional(string, "AtleastOne")            # All | AtleastOne | AtmostOne | None
    preferred_group_member  = optional(string, "exclude")               # exclude | include
    exception_tag           = optional(string, null)
    annotation              = optional(string, "orchestrator:terraform")
    name_alias              = optional(string, null)
    description             = optional(string, null)
    annotations              = optional(map(string), {})
    tags                     = optional(map(string), {})
    relation_to_vrf                  = optional(object({ vrf_name = string }), null)
    relation_to_consumed_contracts   = optional(list(object({ contract_name = string, priority = optional(string, "unspecified") })), null)
    relation_to_provided_contracts   = optional(list(object({ contract_name = string, priority = optional(string, "unspecified"), match_criteria = optional(string, "AtleastOne") })), null)
    relation_to_imported_contracts   = optional(list(object({ imported_contract_name = string, priority = optional(string, "unspecified") })), null)
    relation_to_contract_masters     = optional(list(object({ target_dn = string })), null)
    relation_to_intra_epg_contracts  = optional(list(object({ contract_name = string })), null)
  })
  # validation: name 1-64 chars, charset ^[a-zA-Z0-9_.:-]+$; every enum validated against
  # values confirmed on the live provider schema
}

variable "selectors" {
  type = map(object({
    match_expression = string # REQUIRED
    name             = optional(string, null)
    description      = optional(string, null)
    name_alias       = optional(string, null)
    annotation       = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "epg_selectors" {
  type = map(object({
    match_epg_dn = string # REQUIRED, must match uni/tn-{t}/ap-{a}/epg-{e}
    name         = optional(string, null)
    description  = optional(string, null)
    name_alias   = optional(string, null)
    annotation   = optional(string, "orchestrator:terraform")
  }))
  default = {}
}

variable "tag_selectors" {
  type = map(object({
    match_key      = string # REQUIRED
    match_value    = string # REQUIRED
    value_operator = optional(string, "equals") # contains | equals | regex
    name           = optional(string, null)
    description    = optional(string, null)
    name_alias     = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
  }))
  default = {}
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | ESG Distinguished Name (`uni/tn-{tenant}/ap-{app}/esg-{name}`) | Primary cross-module reference. |
| `name` | ESG name | For composition / audit. |
| `scope` | Scope ID (L3-VNI) | Provider-computed. |
| `pc_tag` | Classification (policy) tag | Provider-computed. |
| `selector_dns` | Map of endpoint-selector key → DN | Empty map if `selectors` is empty. |
| `epg_selector_dns` | Map of EPG-selector key → DN | Empty map if `epg_selectors` is empty. |
| `tag_selector_dns` | Map of tag-selector key → DN | Empty map if `tag_selectors` is empty. |

## 🧠 Architecture Notes

- **One keystone, three selector families.** `aci_endpoint_security_group.this` is the single resource that owns identity, posture, and contract relations; the three selector resource types are each a separate `for_each` map, keyed by a stable natural key you choose — never `count` — so adding or removing one selector never churns the others.
- **The parent is an application profile, not a tenant.** The live provider schema for this resource exposes only `parent_dn`, and its DN format (`uni/tn-{tenant}/ap-{app}/esg-{name}`) places the ESG under the application profile, matching how application EPGs are scoped. Do not pass a tenant DN here.
- **Migrated (plugin-framework) shape throughout.** `annotations`, `tags`, and every `relation_to_*` are typed attributes converted from ergonomic maps/lists in this module. Classic flat `relation_fv_rs_*` attributes and deprecated aliases (`match_t`, `pc_enf_pref`, `pref_gr_memb`) exist on the live schema but are intentionally left unmanaged.
- **Unmanaged when empty.** `annotations` / `tags` pass `null` (not an empty list) when empty, and every `relation_to_*` list/object passes `null` when unset, so the module never fights provider-computed state or forces a relation the caller did not ask for.
- **Immutable identity.** `endpoint_security_group.name` is force-new: a rename destroys and recreates the ESG (and, server-side, every selector under it). The `validation` blocks reject names and enum values that violate ACI rules at plan time, not apply time.
- **Secure by omission.** The minimal call excludes the ESG from the preferred group, leaves intra-ESG isolation unenforced (opt-in), and creates no selectors or contract relations.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `preferred_group_member` | `exclude` — the ESG is not part of contract-free preferred-group reachability | Set to `include`; document the reachability change. |
| `intra_esg_isolation` | `unenforced` — an opt-in posture, not silently loosened by this module | Set to `enforced`, typically paired with `relation_to_intra_epg_contracts`. |
| `shutdown` | `false` — the ESG is active, not withdrawn | Set to `true` for a controlled, reversible maintenance window. |
| `match_criteria` | `AtleastOne` — matches the provider's typical OR-style label semantics | Set to `All`, `AtmostOne`, or `None` for stricter/looser label matching. |
| Contract relations | `null` — none forced | Populate `relation_to_consumed_contracts` / `relation_to_provided_contracts` / `relation_to_imported_contracts` explicitly. |
| `annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the ESG carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `endpoint_security_group` object type and the three selector map types, runs every `name`/enum validation, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `relation_to_vrf` / contract / EPG relations and EPG-selector `match_epg_dn` (server-side `validate_relation_dn`), APIC-side name-collision checks, and the computed `scope` / `pc_tag` returned at apply time.

## 💬 Example Output

```text
$ terraform output
id               = "uni/tn-core-prod/ap-payments/esg-pci-workloads"
name             = "pci-workloads"
scope            = "2949121"
pc_tag           = "32771"
selector_dns     = {
  "pci-subnet" = "uni/tn-core-prod/ap-payments/esg-pci-workloads/epselector-[ip=='10.20.30.0/24']"
}
epg_selector_dns = {}
tag_selector_dns = {}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `endpoint_security_group.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `endpoint_security_group.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `application_profile_dn must be an application profile DN of the form uni/tn-{tenant}/ap-{name}` | Wrong DN passed (e.g. a tenant DN) | Pass the **application profile's** `id`, not the tenant's. |
| Changing `name` wants to destroy/recreate the ESG | `endpoint_security_group.name` is immutable (force-new) | Treat a rename as a migration; expect the ESG and its selectors to be replaced. |
| Apply fails validating a contract/VRF/EPG relation | The referenced object does not exist yet | Create the referenced object first (or in the same apply); do not disable `validate_relation_dn`. |
| Changing a selector's match criteria replaces it instead of updating | Selector DN is derived from the match criteria | Expected behavior — plan for a brief selector replacement, not an in-place update. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_endpoint_security_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_security_group)
- Cisco ACI provider — [`aci_endpoint_security_group_selector`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_security_group_selector)
- Cisco ACI provider — [`aci_endpoint_security_group_epg_selector`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_security_group_epg_selector)
- Cisco ACI provider — [`aci_endpoint_security_group_tag_selector`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_security_group_tag_selector)
- Cisco APIC object model — class `fvESg` (endpoint security group) and its selector classes `fvEPSelector`, `fvEPgSelector`, `fvTagSelector`.
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-vrf`, `terraform-aci-application-profile`, `terraform-aci-application-epg`, `terraform-aci-contract`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
