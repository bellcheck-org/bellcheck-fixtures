#![no_std]

//! BELL001 fixed fixture: keys storage by `to.address()` and publishes `to.id()`.
//!
//! A call with a `W` address is expected to succeed.
//! `bellcheck scan` must be clean for BELL001 here.

use soroban_sdk::{contract, contractevent, contractimpl, Address, Env, MuxedAddress};

#[contractevent]
pub struct Deposit {
    to: Address,
    to_muxed_id: Option<u64>,
    amount: i128,
}

#[contract]
pub struct Bell001Fixed;

#[contractimpl]
impl Bell001Fixed {
    /// FIX: store under the base address, not under the muxed value.
    pub fn record(env: Env, to: MuxedAddress, amount: i128) {
        let base = to.address();
        env.storage().persistent().set(&base, &amount);
        Deposit { to: base, to_muxed_id: to.id(), amount }.publish(&env);
    }

    /// Reads the amount stored under the base address.
    pub fn amount(env: Env, to: MuxedAddress) -> Option<i128> {
        env.storage().persistent().get(&to.address())
    }
}
