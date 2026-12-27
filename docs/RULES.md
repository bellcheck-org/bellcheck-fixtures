# Bellcheck rules

Every finding carries: rule id, severity, confidence, location when it applies, message, fix hint and source links. Rule metadata lives in code (`RuleMeta`) and matches this file.

## POC rules

### BELL001 muxed-storage-key

- **Severity:** error. **Confidence:** high.
- **Kind:** per-file rule over each function body.
- **What it flags:** a value of type `MuxedAddress` (a parameter, or a local bound from one) used as a storage key, directly or inside a tuple, array, or tuple-struct, struct or enum constructor, in a call to `env.storage().<persistent|instance|temporary>().<get|set|has|remove|extend_ttl>(KEY, ...)`.
- **Why:** Protocol 30 "Bell" (CAP-84). A muxed contract address cannot be used in a contract storage key. The host traps.
- **Fix:** key storage by `to.address()` (the underlying `G...` or `C...` address). Put `to.id()` in events, or in the stored value, when you need to attribute deposits to one customer.

Flagged:

```rust
use soroban_sdk::{contract, contractimpl, Env, MuxedAddress};

#[contract]
pub struct Vault;

#[contractimpl]
impl Vault {
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        // BELL001: `to` is a MuxedAddress and is used as the storage key.
        env.storage().persistent().set(&to, &amount);
    }
}
```

Fixed:

```rust
use soroban_sdk::{contract, contractevent, contractimpl, Address, Env, MuxedAddress};

#[contractevent]
pub struct Deposit {
    #[topic]
    to: Address,
    to_muxed_id: Option<u64>,
    amount: i128,
}

#[contract]
pub struct Vault;

#[contractimpl]
impl Vault {
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        let base = to.address();
        env.storage().persistent().set(&base, &amount);
        Deposit { to: base, to_muxed_id: to.id(), amount }.publish(&env);
    }
}
```

- **Not flagged:** keys that use `to.address()`; plain `Address` keys.
- **Testnet proof:** `docs/EVIDENCE.md`, entry EV-001, fixtures `bell001_broken` and `bell001_fixed`.
- **Sources:**
  - Bell, Protocol 30 upgrade guide: <https://stellar.org/blog/developers/bell-protocol-30-upgrade-guide>
  - CAP-84: <https://github.com/stellar/stellar-protocol/blob/master/core/cap-0084.md>
  - Soroban Rust SDK v30 release notes: <https://github.com/stellar/rs-soroban-sdk/releases/tag/v30.0.0>

### BELL002 plain-address-destination

- **Severity:** warn. **Confidence:** medium.
- **Kind:** per-file rule over `#[contractimpl]` blocks, both inherent impls and trait impls. Test code is skipped.
- **What it flags:** a `pub fn` (or a trait-impl method without `pub`) whose name is in the transfer-like list (default: `transfer`, `deposit`, `pay`, `mint`, `send`, `withdraw`, `credit`, `fund`) and that has a destination parameter typed as plain `Address`. Destination names have two tiers: strong names (`to`, `dest`, `destination`, `recipient`, `receiver`, `beneficiary`) are always checked; weaker names (`from`, `user`, `account`) are checked only when the function has no strong destination name and takes no `MuxedAddress` parameter.
- **Why:** Protocol 30. A function declared with a plain `Address` rejects a `W` (muxed contract) address. A function declared with `MuxedAddress` accepts both plain and muxed addresses.
- **This is a review prompt, not a bug.** The message starts with "Review prompt (compatibility, not a bug)". A contract that never wants muxed addresses needs no change. Treat each finding as a question: should this function accept deposits to `W` addresses? When the function is a trait-impl method, the message notes that the signature comes from the trait.
- **Fix:** if yes, change the destination parameter to `MuxedAddress`, use `to.address()` for the address that holds the balance or authorizes, and publish `to.id()` in events. If no, ignore the finding.

Flagged:

```rust
use soroban_sdk::{contract, contractimpl, Address, Env};

#[contract]
pub struct Vault;

#[contractimpl]
impl Vault {
    // BELL002: `to` is a plain Address, so the host rejects W and M addresses.
    pub fn deposit(env: Env, to: Address, amount: i128) {
        env.storage().persistent().set(&to, &amount);
    }
}
```

Fixed (accepts plain and muxed addresses):

```rust
use soroban_sdk::{contract, contractimpl, Address, Env, MuxedAddress};

#[contract]
pub struct Vault;

#[contractimpl]
impl Vault {
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        let base: Address = to.address();
        env.storage().persistent().set(&base, &amount);
        // Publish to.id() in a Deposit event for attribution.
    }
}
```

- **Not flagged:** destination typed `MuxedAddress`; weaker names (`from`, `user`, `account`) when a strong destination name or a `MuxedAddress` parameter is present; functions whose name is not in the transfer-like list; private and `pub(crate)` functions of an inherent impl; contract functions with no destination-like parameter; impl blocks behind `#[cfg(test)]`; files named `test.rs`, `tests.rs`, `*_test.rs` or `*_tests.rs`; files under a `tests` directory.
- **Testnet proof:** `docs/EVIDENCE.md`, entry EV-002, fixtures `bell002_broken` and `bell002_fixed`.
- **Sources:**
  - Bell, Protocol 30 upgrade guide: <https://stellar.org/blog/developers/bell-protocol-30-upgrade-guide>
  - Soroban Rust SDK v30 post: <https://stellar.org/blog/developers/soroban-rust-sdk-v30>

### BELL003 muxed-id-assumes-account

- **Severity:** warn. **Confidence:** low.
- **Kind:** per-file rule over each function body. Test files, `#[cfg(test)]` functions and `#[cfg(test)]` impl blocks are skipped.
- **What it flags:** a call to `.id()` on a value known to be a `MuxedAddress` (a parameter typed `MuxedAddress`, an alias of it, or a local bound from one, including through `clone()`).
- **Why:** Protocol 30 "Bell" (CAP-84). Before v30 a muxed address with an id was always a muxed account (`M...`). In v30 it may also be a muxed contract (`W...`). A contract that reads `id()` must not assume the base address is an account. Use `address()` for the address that holds a balance or authorizes; keep `id()` for events and off-chain attribution.
- **This is a review prompt, not a bug.** The message starts with "Review prompt". Reading `id()` for an event or for stored attribution data is correct and needs no change.
- **Fix:** if the code uses the id as an account identity, use `to.address()` for the address that holds the balance or authorizes, and keep `to.id()` only in events or stored attribution data.

Flagged:

```rust
#[contractimpl]
impl Vault {
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        // BELL003: the id alone is used as the storage key.
        env.storage().persistent().set(&to.id().unwrap(), &amount);
    }
}
```

Fine (review prompt only; the id is used in an event):

```rust
#[contractimpl]
impl Vault {
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        let base = to.address();
        env.storage().persistent().set(&base, &amount);
        Deposit { to: base, to_muxed_id: to.id(), amount }.publish(&env);
    }
}
```

- **Not flagged:** code that only calls `to.address()`; `.id()` used directly as a struct field value (the event pattern `to_muxed_id: to.id()`); `.id()` on values that are not typed `MuxedAddress`; `.id()` in test files, `#[cfg(test)]` functions and impl blocks, or helper functions that receive an `Address` or `u64`. An `.id()` passed as an argument to a helper call, such as an event helper, is flagged as a review prompt. An `.id()` nested inside a call in a struct field is also flagged.
- **Testnet proof:** none. BELL003 is a low-confidence review prompt on the SDK v30 migration note.
- **Sources:**
  - Soroban Rust SDK v30 post: <https://stellar.org/blog/developers/soroban-rust-sdk-v30>
  - Soroban Rust SDK v30 release notes: <https://github.com/stellar/rs-soroban-sdk/releases/tag/v30.0.0>

### BELL004 custom-account-external-ref

- **Severity:** warn. **Confidence:** medium.
- **Kind:** per-file rule over `__check_auth` functions in `#[contractimpl]` blocks, inherent or trait impl. Test code is skipped.
- **What it flags:** a `__check_auth` function whose body names a contract-creation context (`CreateContractHostFn`, `CreateContractWithCtorHostFn` or `CreateContract`), inspects an executable (`ContractExecutable` or an `executable` field), and has no `ExternalRef` anywhere in the body.
- **Why:** Protocol 28 "Adapter" (CAP-85). When a custom account authorizes contract creation, the host passes a `ContractExecutable` that can now be `ContractExecutable::ExternalRef`. Code built with an older SDK panics when it unpacks that variant. A match on `ContractExecutable` needs an arm for `ExternalRef`.
- **Fix:** add a match arm for `ContractExecutable::ExternalRef` and decide whether the account authorizes deployments from an executable reference. An account that rejects all contract-creation contexts is not flagged.

Flagged:

```rust
#[contractimpl]
impl CustomAccountInterface for Account {
    type Signature = ();
    type Error = Error;

    fn __check_auth(env: Env, payload: Hash<32>, signature: (), auth_contexts: Vec<Context>) -> Result<(), Error> {
        for context in auth_contexts.iter() {
            if let Context::CreateContractHostFn(create) = context {
                // BELL004: no arm for ContractExecutable::ExternalRef.
                match create.executable {
                    ContractExecutable::Wasm(_) => {}
                }
            }
        }
        Ok(())
    }
}
```

- **Not flagged:** an `__check_auth` with an `ExternalRef` arm; an `__check_auth` that rejects all contract-creation contexts; an `__check_auth` that does not inspect the executable; helper functions that `__check_auth` calls; test code.
- **Testnet proof:** none. There is no on-chain fixture for BELL004. It is proven by unit tests and the SDK v28 migration note.
- **Sources:**
  - Adapter, Protocol 28 upgrade guide: <https://stellar.org/blog/developers/adapter-protocol-28-upgrade-guide>
  - Soroban Rust SDK v28 release notes: <https://github.com/stellar/rs-soroban-sdk/releases/tag/v28.0.0>

### BELL005 sdk-cli-mismatch

- **Severity:** error. **Confidence:** high.
- **Kind:** whole-project rule.
- **What it flags:** two checks.
  1. **Lockfile conflict.** `Cargo.lock` contains soroban-sdk packages with more than one major version, for example 22.0.1 and 30.0.0. Reported at the `Cargo.lock` path.
  2. **CLI too old.** A soroban-sdk is present and the stellar-cli version is known and older than the SDK needs:
     - soroban-sdk 30 and later: stellar-cli major version equal to or greater than the SDK major version, minimum 30.0.0. The Protocol 30 guide and the hackathon resources recommend stellar-cli 30.0.1. A wasm build with an older CLI fails with `error: soroban-sdk requires stellar-cli v30.0.0+ to build a contract`.
     - soroban-sdk 28: stellar-cli 25.2.0 or newer (required for the wasm build with spec shaking v2).
- **Lockfile source:** the nearest `Cargo.lock` from the scanned path up to the filesystem root. If there is none and the target is a directory, the rule checks every `Cargo.lock` under the target, skips `target`, `node_modules`, `out` and hidden directories, and reports each crate lockfile at its own path. If there is still no lockfile, the rule emits no finding and the report shows a "no Cargo.lock" note.
- **CLI version source:** the `--stellar-cli <version>` option, or `stellar version` found on `PATH` and run by the CLI layer. If the version is not known, the rule emits no finding and the report shows a "not checked" note.
- **Fix:** align every dependency on one soroban-sdk major and regenerate `Cargo.lock`; upgrade stellar-cli to the minimum version above (30.0.1 for SDK 30).
- **Proof:** lockfile samples in `crates/bellcheck-core/testdata/bell005/` and the documented build error above.
- **Sources:**
  - Soroban Rust SDK v30 release notes: <https://github.com/stellar/rs-soroban-sdk/releases/tag/v30.0.0>
  - Soroban Rust SDK v30 migration guide: <https://docs.rs/soroban-sdk/30.0.0/soroban_sdk/_migrating/index.html>
  - Soroban Rust SDK v28 release notes: <https://github.com/stellar/rs-soroban-sdk/releases/tag/v28.0.0>
  - Contract setup (CLI vs SDK rule): <https://developers.stellar.org/docs/build/smart-contracts/getting-started/setup>

### BELL002C chain-plain-address-destination

- **Severity:** warn. **Confidence:** medium.
- **Kind:** chain rule, run by `bellcheck chain <contract-id>` (Stellar RPC, read-only, no keys) or `bellcheck chain --wasm <FILE>` (local Wasm, no network).
- **What it flags:** the same function and destination name rules as BELL002, applied to the function spec read from a deployed contract or a local Wasm file. A transfer-like function with a plain `Address` destination is flagged. Strong destination names are always checked; weaker names (`from`, `user`, `account`) only when the function has no strong destination name and no `MuxedAddress` input.
- **Why:** same as BELL002. The source code may not be public, or may differ from the deployed Wasm. The spec shows the real input names and types.
- **Fix:** if the contract should accept muxed addresses, change the destination parameter to `MuxedAddress` in the source and redeploy. If not, no change is needed.
- **Reads:** for a deployed contract, `getLedgerEntries` for the contract instance entry, then the contract code entry, then the `contractspecv0` custom section. For an external executable reference it resolves the owner contract's persistent tag entry to the Wasm hash first. Report notes show the executable kind and the number of functions read, plus the Wasm hash for a remote check.
- **Source line:** pass `--source <PATH>` with the crate or workspace source. Each finding whose function and parameter name match local source gets a file and line. Without `--source`, the finding has no file location.
- **Not flagged:** a `MuxedAddress` destination; functions that are not transfer-like; helpers called by the contract. A Stellar Asset Contract has no Wasm spec, so the command stops with an error message. A contract ID and `--wasm` cannot be given together.
- **Testnet proof:** `docs/EVIDENCE.md`, section "BELL002C deployed-contract check", on `bell002_broken` (1 warning) and `bell002_fixed` (0 findings), and EV-003 on a child contract with a CAP-85 external executable reference (1 warning at source line 18).
- **Sources:**
  - Bell, Protocol 30 upgrade guide: <https://stellar.org/blog/developers/bell-protocol-30-upgrade-guide>
  - Soroban Rust SDK v30 post: <https://stellar.org/blog/developers/soroban-rust-sdk-v30>

## Not built yet

- HTML single-file report, `bellcheck.toml` config, rule documentation generation, demo video.
