# bellcheck-fixtures

The fixture contracts and the recorded testnet evidence for [Bellcheck](https://github.com/bellcheck-org/bellcheck).

These small Soroban contracts prove each Bellcheck rule against real Protocol 30 behavior on Stellar testnet. This repository is a standalone copy of three things from `bellcheck`, so you can read the "runs on Stellar" proof without cloning the tool:

- `fixtures/`: broken and fixed contracts for BELL001 and BELL002, plus the CAP-85 external reference owner (soroban-sdk 30.0.0, separate Cargo workspace).
- `scripts/deploy-fixtures.sh`: builds, deploys and invokes them on testnet.
- `docs/EVIDENCE.md`: real contract IDs, `W` addresses and transaction hashes.

> **Status:** the fixtures ran on Stellar testnet on 27 December 2026. `docs/EVIDENCE.md` holds the real contract IDs, `W` addresses, transaction hashes and observed results, including the CAP-85 external executable reference check (EV-003).

## The contracts

| Contract | Rule | What it does | Expected on testnet |
|---|---|---|---|
| `bell001_broken` | BELL001 | Stores the deposit under the `MuxedAddress` itself. | Call `record` with a `W` address traps in the host. |
| `bell001_fixed` | BELL001 | Stores under `to.address()` and publishes `to.id()`. | Call `record` with a `W` address succeeds. |
| `bell002_broken` | BELL002 | `deposit(env, to: Address, amount)` takes a plain `Address`. | Call with a `W` address is rejected. Control call with a plain `G` address succeeds. |
| `bell002_fixed` | BELL002 | `deposit(env, to: MuxedAddress, amount)` takes a `MuxedAddress`. | Call with a `W` address succeeds. |
| `external_ref_owner` | BELL002C (CAP-85) | Stores a Wasm hash in an executable reference entry and deploys a child contract that uses it. | The child has an `ExternalRef` executable. `bellcheck chain <child>` resolves the owner's entry to the Wasm hash and reports the BELL002C warning. |

BELL005 has no on-chain fixture. It is proven by lockfile samples and the documented stellar-cli build error. See [bellcheck](https://github.com/bellcheck-org/bellcheck).

## How to run

Needs Stellar CLI 30.0.1 and Python 3 (only to encode `W` addresses, per SEP-23).

```sh
git clone https://github.com/bellcheck-org/bellcheck-fixtures.git
cd bellcheck-fixtures
cargo check --manifest-path fixtures/Cargo.toml     # type-check on the host
./scripts/deploy-fixtures.sh                        # deploy and invoke on testnet (spends testnet resources)
```

The deploy script uses a throwaway testnet identity from the stellar CLI keystore and prints contract IDs, transaction hashes and the observed result of each call. Paste real output into `docs/EVIDENCE.md` with the date.

## Source of truth

`bellcheck` is the source of truth. The files here are an identical copy of `fixtures/`, `scripts/deploy-fixtures.sh` and `docs/EVIDENCE.md` from that repository. `make demo` in `bellcheck` runs offline from one clone and does not need this repository.
