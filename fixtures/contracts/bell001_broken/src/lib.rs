#![no_std]

//! BELL001 broken fixture: uses a `MuxedAddress` as a storage key.
//!
//! Under Protocol 30 (CAP-84) a muxed contract address cannot be used as a
//! storage key. A call with a `W` address is expected to trap in the host.
//! `bellcheck scan` must report BELL001 here.

use soroban_sdk::{contract, contractimpl, Env, MuxedAddress};

#[contract]
pub struct Bell001Broken;

#[contractimpl]
impl Bell001Broken {
    /// BUG: the muxed address itself is the storage key.
    pub fn record(env: Env, to: MuxedAddress, amount: i128) {
        env.storage().persistent().set(&to, &amount);
    }

    /// Reads the amount stored under the muxed address.
    pub fn amount(env: Env, to: MuxedAddress) -> Option<i128> {
        env.storage().persistent().get(&to)
    }
}
