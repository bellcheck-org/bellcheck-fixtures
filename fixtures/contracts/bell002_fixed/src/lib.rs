#![no_std]

//! BELL002 fixed fixture: the deposit destination is a `MuxedAddress`.
//!
//! `MuxedAddress` accepts plain (`G`, `C`) and muxed (`M`, `W`) addresses.
//! A call with a `W` address is expected to succeed.
//! `bellcheck scan` must be clean for BELL002 here.

use soroban_sdk::{contract, contractevent, contractimpl, symbol_short, Address, Env, MuxedAddress};

#[contractevent]
pub struct Deposit {
    #[topic]
    to: Address,
    to_muxed_id: Option<u64>,
    amount: i128,
}

#[contract]
pub struct Bell002Fixed;

#[contractimpl]
impl Bell002Fixed {
    /// FIX: `MuxedAddress` accepts plain and muxed addresses.
    pub fn deposit(env: Env, to: MuxedAddress, amount: i128) {
        let base = to.address();
        let key = (symbol_short!("deposit"), base.clone());
        env.storage().persistent().set(&key, &amount);
        Deposit { to: base, to_muxed_id: to.id(), amount }.publish(&env);
    }

    /// Reads the amount deposited for `to`.
    pub fn amount(env: Env, to: MuxedAddress) -> Option<i128> {
        let key = (symbol_short!("deposit"), to.address());
        env.storage().persistent().get(&key)
    }
}
