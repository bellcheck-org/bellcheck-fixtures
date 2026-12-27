#![no_std]

//! Owner fixture for a CAP-85 external executable reference.
//!
//! `publish` stores a Wasm hash in a persistent executable reference entry
//! owned by this contract. `deploy` creates a child contract whose executable
//! is an external reference to that entry. The child runs the published Wasm.

use soroban_sdk::{
    contract, contractimpl, Address, BytesN, ContractExecutable, ContractExecutableRef, Env, String,
};

#[contract]
pub struct ExternalRefOwner;

#[contractimpl]
impl ExternalRefOwner {
    /// Store `wasm_hash` as the executable reference entry for `tag`.
    pub fn publish(env: Env, tag: String, wasm_hash: BytesN<32>) {
        env.executable_refs().set(&tag, &wasm_hash);
    }

    /// Create a child contract that uses the reference entry `tag`.
    pub fn deploy(env: Env, tag: String) -> Address {
        let owner = env.current_contract_address();
        let salt = [7u8; 32];
        env.deployer().with_current_contract(salt).deploy_contract(
            ContractExecutable::ExternalRef(ContractExecutableRef { owner, tag }),
            (),
        )
    }
}
