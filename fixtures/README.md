# Bellcheck fixtures

Small Soroban contracts that prove each Bellcheck rule against real Protocol 30 behavior on Stellar testnet. They live inside the `bellcheck` repository so that one clone runs the whole demo.

This directory is its own Cargo workspace. It is excluded from the root workspace so soroban-sdk 30 cannot collide with the tool's dependencies.

- soroban-sdk: `30.0.0` (pinned)
- Build tool: Stellar CLI `30.0.1`
- Network: Stellar testnet (Protocol 30)

## Contracts

| Contract | Rule | What it does | Expected on testnet |
|---|---|---|---|
| `bell001_broken` | BELL001 | Stores the deposit under the `MuxedAddress` itself. | Call `record` with a `W` address traps in the host. |
| `bell001_fixed` | BELL001 | Stores under `to.address()` and publishes `to.id()`. | Call `record` with a `W` address succeeds. |
| `bell002_broken` | BELL002 | `deposit(env, to: Address, amount)` takes a plain `Address`. | Call with a `W` address is rejected. Control call with a plain `G` address succeeds. |
| `bell002_fixed` | BELL002 | `deposit(env, to: MuxedAddress, amount)` takes a `MuxedAddress`. | Call with a `W` address succeeds. |
| `external_ref_owner` | BELL002C (CAP-85) | Stores a Wasm hash in an executable reference entry and deploys a child contract that uses it. | The child has an `ExternalRef` executable. `bellcheck chain <child>` resolves the owner's entry to the Wasm hash and reports the BELL002C warning. |

`bellcheck scan fixtures/contracts/<name>` must flag each broken contract and leave each fixed one clean.

## Commands

From the repository root:

```sh
cargo check --manifest-path fixtures/Cargo.toml     # type-check the fixtures on the host
stellar contract build --manifest-path fixtures/Cargo.toml   # build wasm (needs stellar-cli 30.0.1)
make demo-live                                       # build, deploy and invoke on testnet
```

`make demo-live` records real contract IDs and transaction hashes. Paste them into `docs/EVIDENCE.md`, then copy the same files to the `bellcheck-fixtures` repository.

## Source of truth

`bellcheck` is the source of truth. `bellcheck-fixtures` holds an identical copy of `fixtures/`, `scripts/deploy-fixtures.sh` and `docs/EVIDENCE.md` for readers who want the proof without the tool.
