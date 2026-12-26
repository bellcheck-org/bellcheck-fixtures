#![no_std]

//! BELL002 broken fixture: the deposit destination is a plain `Address`.
//!
//! Under Protocol 30 a plain `Address` parameter rejects `W` (muxed contract)
//! and `M` (muxed account) addresses. A call with a `W` address is expected
//! to be rejected; a control call with a plain `G` address is expected to
//! succeed. `bellcheck scan` must report BELL002 here.

use soroban_sdk::{contract, contractimpl, symbol_short, Address, Env};

#[contract]
pub struct Bell002Broken;

#[contractimpl]
impl Bell002Broken {
    /// BUG for muxed addresses: `to` is a plain `Address`.
    pub fn deposit(env: Env, to: Address, amount: i128) {
        let key = (symbol_short!("deposit"), to);
        env.storage().persistent().set(&key, &amount);
    }

    /// Reads the amount deposited for `to`.
    pub fn amount(env: Env, to: Address) -> Option<i128> {
        let key = (symbol_short!("deposit"), to);
        env.storage().persistent().get(&key)
    }
}
