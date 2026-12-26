# Testnet evidence

This file holds only real contract IDs, addresses and transaction hashes, pasted from real command output. Never invent a value here.

- Network: Stellar testnet (Protocol 30).
- Fixtures built with soroban-sdk 30.0.0 and stellar-cli 30.0.1.
- Explorer base: `https://stellar.expert/explorer/testnet`

## Current status

No testnet runs are recorded yet. Run `make demo-live` and paste the real output below, with the date.

Expected entries:

| Entry | Rule | Fixture | Expected result |
|---|---|---|---|
| EV-001 | BELL001 | `bell001_broken` | Call with a `W` address fails with a host trap (exact error text to be recorded). |
| EV-001 | BELL001 | `bell001_fixed` | Call with a `W` address succeeds. |
| EV-002 | BELL002 | `bell002_broken` | Call with a `W` address is rejected (exact error text to be recorded). Control call with a plain `G` address succeeds. |
| EV-002 | BELL002 | `bell002_fixed` | Call with a `W` address succeeds. |

BELL005 has no on-chain fixture. Its proof is the documented build error `error: soroban-sdk requires stellar-cli v30.0.0+ to build a contract` and the lockfile samples in `crates/bellcheck-core/testdata/bell005/`.

## Entry format

```text
### EV-001 bell001_broken
- Date: YYYY-MM-DD
- Rule: BELL001
- Network: testnet
- Contract ID: C...
- Wasm hash: ...
- Call (expected: fail):
  - Command: stellar contract invoke --network testnet --id C... -- record --to W... --amount 100
  - Transaction hash: ...
  - Result: (pasted real output)
  - Explorer: https://stellar.expert/explorer/testnet/tx/...
```
