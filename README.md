# bellcheck-fixtures

The fixture contracts and the recorded testnet evidence for [Bellcheck](https://github.com/bellcheck-org/bellcheck).

Landing page and sample report: <https://bellcheck-org.github.io/bellcheck/>. Testnet evidence and contract IDs: [`docs/EVIDENCE.md`](docs/EVIDENCE.md).

Use these Soroban contracts to reproduce migration behavior and check scanner results. This repository maintains the following files.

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

## Contributing

Submit contract, deployment and evidence changes here. Include a failing case, a working control and the command used to compare them. Record simulation failures separately from submitted transactions. Local checks need no funded identity. Leave deployment to a maintainer unless explicitly coordinated.

The CLI keeps an offline snapshot. After merging changes, maintainers should refresh the matching files in the CLI, record the fixtures commit in the pull request and run `make demo`. Rule definitions live in [the CLI rule reference](https://github.com/bellcheck-org/bellcheck/blob/main/docs/RULES.md).

## Check the contracts locally

With Python 3.8+ and a built Bellcheck CLI, run the following from this repository.

```sh
python3 scripts/check-fixtures.py ../bellcheck/target/debug/bellcheck
```

Omit the binary path if Bellcheck is on PATH. The check scans source offline and compares both rule IDs and exit codes. Expect two BELL001 findings (write and read), one BELL002 warning and two clean controls. This checks scanner behavior only. Keep live testnet observations in [EVIDENCE.md](docs/EVIDENCE.md).
