# Testnet evidence

This file holds only real contract IDs, addresses and transaction hashes, pasted from real command output. Never invent a value here.

- Network: Stellar testnet (Protocol 30), 27 December 2026.
- Fixtures built with soroban-sdk 30.0.0 and stellar-cli 30.0.1.
- Explorer base: `https://stellar.expert/explorer/testnet`
- Command: `./scripts/deploy-fixtures.sh` (same as `make demo-live`), with throwaway identity `bellcheck-fixture`, funded by friendbot.
- Control plain address: `GBCYC65LVL4O6FJG567MQB3OPIEL5AR5TONCKUB6AMDMI7A6PEK22MI6`
- A `W` address is a muxed contract address: a `C` contract address plus a 64-bit id (`1` here), encoded per SEP-23.
- A failed call stops at transaction simulation, so no transaction is submitted and no hash exists for it. Failed calls show the CLI error text and exit status 1.

## Observed results

| Entry | Rule | Fixture | Call | Observed result |
|---|---|---|---|---|
| EV-001 | BELL001 | `bell001_broken` | `record` with a `W` address | Fails at simulation: `HostError: Error(Storage, InvalidInput)`, exit 1. |
| EV-001 | BELL001 | `bell001_fixed` | `record` with a `W` address | Succeeds. Event shows `to` as the `C` address and `to_muxed_id: 1`. `amount` returns `"100"`. |
| EV-002 | BELL002 | `bell002_broken` | `deposit` with a `W` address | Fails at simulation: `HostError: Error(WasmVm, InvalidAction)`, exit 1. |
| EV-002 | BELL002 | `bell002_broken` | `deposit` with the plain `G` address | Succeeds, exit 0. |
| EV-002 | BELL002 | `bell002_fixed` | `deposit` with a `W` address | Succeeds. Event shows `to` as the `C` address and `to_muxed_id: 1`. `amount` returns `"100"`. |
| EV-003 | BELL002C | `external_ref_owner` child | `bellcheck chain <child>` | Resolves `ExternalRef` from the owner to Wasm hash `903497...`, 1 warning `BELL002C` for `deposit`, at source line 18, exit 1. |

BELL005 has no on-chain fixture. Its proof is the documented build error `error: soroban-sdk requires stellar-cli v30.0.0+ to build a contract` and the lockfile samples in `crates/bellcheck-core/testdata/bell005/`.

## EV-001 BELL001 muxed-storage-key

### EV-001 bell001_broken

- Date: 2026-12-27
- Rule: BELL001
- Network: testnet
- Contract ID: `CB6WAHLJMCSVNIPQR4QALTNK7DOCMG6I77BOQYFXI5QQI5MEAZWAVXH7`
- Wasm hash: `f47c843893491c3cfdc09a7a1cd1a64a4f3ab770525cb1b54596d7bb0b6a8c64`
- Deploy transaction hash: `6659d2e148bda7ecff4d5fa8fdc010ee6539ef765b2b5d41eaa3b0b4a66fb949`
- Deploy explorer: https://stellar.expert/explorer/testnet/tx/6659d2e148bda7ecff4d5fa8fdc010ee6539ef765b2b5d41eaa3b0b4a66fb949
- Muxed address `W` (id 1): `WB6WAHLJMCSVNIPQR4QALTNK7DOCMG6I77BOQYFXI5QQI5MEAZWAUAAAAAAAAAAAAHCAE`
- Call (expected: fail):
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CB6WAHLJMCSVNIPQR4QALTNK7DOCMG6I77BOQYFXI5QQI5MEAZWAVXH7 -- record --to WB6WAHLJMCSVNIPQR4QALTNK7DOCMG6I77BOQYFXI5QQI5MEAZWAUAAAAAAAAAAAAHCAE --amount 100`
  - Transaction hash: none (simulation failed)
  - Result: `error: transaction simulation failed: HostError: Error(Storage, InvalidInput)`
  - Exit status: 1

### EV-001 bell001_fixed

- Date: 2026-12-27
- Rule: BELL001
- Network: testnet
- Contract ID: `CD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYYMN`
- Wasm hash: `1a69412244b7a0896c28a8b073029d20932fe2e2c4d817d8e8f0a86ad8fc5d2c`
- Deploy transaction hash: `eee39c2999c7b3f0f6e75bbea6718d043b46e214d8cb02742882db7a99baeaf0`
- Deploy explorer: https://stellar.expert/explorer/testnet/tx/eee39c2999c7b3f0f6e75bbea6718d043b46e214d8cb02742882db7a99baeaf0
- Muxed address `W` (id 1): `WD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYAAAAAAAAAAAAEICK`
- Call (expected: success):
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYYMN -- record --to WD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYAAAAAAAAAAAAEICK --amount 100`
  - Transaction hash: `265b725c3d7adbf20d7b66223622bb2989929d7d2de392d17fe9e01411e29da4`
  - Result: `Success - Event: ::bell001_fixed::Deposit (deposit), to: "CD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYYMN", to_muxed_id: 1, amount: "100"`
  - Explorer: https://stellar.expert/explorer/testnet/tx/265b725c3d7adbf20d7b66223622bb2989929d7d2de392d17fe9e01411e29da4
  - Exit status: 0
- Read-only call:
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYYMN -- amount --to WD5CGRQO2NA3ZXOPZ2MEMI4H7I7KMWP4GGHHMUC36IORRDBHZKBZYAAAAAAAAAAAAEICK`
  - Result: `"100"` (simulated read-only, no transaction)
  - Exit status: 0

## EV-002 BELL002 plain-address-destination

### EV-002 bell002_broken

- Date: 2026-12-27
- Rule: BELL002
- Network: testnet
- Contract ID: `CBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJFKSA`
- Wasm hash: `9034971ce5d5ab0f1c7911bad18b058e6eafb3cd179efd5098689d9dcbab0bff`
- Deploy transaction hash: `f86254e0be3546925a559a4bcbc37e7bd1d45364f1cbec6e8eb59e3893121d5c`
- Deploy explorer: https://stellar.expert/explorer/testnet/tx/f86254e0be3546925a559a4bcbc37e7bd1d45364f1cbec6e8eb59e3893121d5c
- Muxed address `W` (id 1): `WBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJEAAAAAAAAAAAAEPUK`
- Call (expected: fail):
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJFKSA -- deposit --to WBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJEAAAAAAAAAAAAEPUK --amount 100`
  - Transaction hash: none (simulation failed)
  - Result: `error: transaction simulation failed: HostError: Error(WasmVm, InvalidAction)`
  - Exit status: 1
- Control call (expected: success):
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJFKSA -- deposit --to GBCYC65LVL4O6FJG567MQB3OPIEL5AR5TONCKUB6AMDMI7A6PEK22MI6 --amount 100`
  - Transaction hash: `35561c3017eb208dbcc2e46e0c9451c5068796e59e29bfde9944eecb0f710242`
  - Result: `Success`
  - Explorer: https://stellar.expert/explorer/testnet/tx/35561c3017eb208dbcc2e46e0c9451c5068796e59e29bfde9944eecb0f710242
  - Exit status: 0

### EV-002 bell002_fixed

- Date: 2026-12-27
- Rule: BELL002
- Network: testnet
- Contract ID: `CCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VDCZJ`
- Wasm hash: `6b4e87e6dc1e416406eaec9e6da92daffbc04816cef8078370a41db54b2ef94d`
- Deploy transaction hash: `89289175300bcc31e48e3b6cb85dcaa70291aa691b5a143ef4d05f283d4bb238`
- Deploy explorer: https://stellar.expert/explorer/testnet/tx/89289175300bcc31e48e3b6cb85dcaa70291aa691b5a143ef4d05f283d4bb238
- Muxed address `W` (id 1): `WCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VCAAAAAAAAAAAAE4UO`
- Call (expected: success):
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VDCZJ -- deposit --to WCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VCAAAAAAAAAAAAE4UO --amount 100`
  - Transaction hash: `d69307377bc30dfc4543e1ec947ace5534d56e50da938f3bbcc91cb493e60c38`
  - Result: `Success - Event: ::bell002_fixed::Deposit (deposit), to: "CCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VDCZJ", to_muxed_id: 1, amount: "100"`
  - Explorer: https://stellar.expert/explorer/testnet/tx/d69307377bc30dfc4543e1ec947ace5534d56e50da938f3bbcc91cb493e60c38
  - Exit status: 0
- Read-only call:
  - Command: `stellar contract invoke --network testnet --source bellcheck-fixture --id CCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VDCZJ -- amount --to WCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VCAAAAAAAAAAAAE4UO`
  - Result: `"100"` (simulated read-only, no transaction)
  - Exit status: 0

## BELL002C deployed-contract check

Run on 27 December 2026 against the deployed BELL002 fixtures on Stellar testnet. Command: `bellcheck chain <contract-id>` with the default public testnet RPC endpoint. Read-only; no keys.

### BELL002C bell002_broken

- Contract ID: `CBTOJQRMDII3VKX6VLC7RMMP6R6VJIZCCIIZL2CT5TZJ76VWYAOJFKSA`
- Wasm hash: `9034971ce5d5ab0f1c7911bad18b058e6eafb3cd179efd5098689d9dcbab0bff`
- Spec: 2 functions read (`amount`, `deposit`).
- Result: 1 warning, `BELL002C`: `deposit` takes `to` as a plain `Address`. Exit status 1 with `--fail-on warn`.

### BELL002C bell002_fixed

- Contract ID: `CCSOGFOIPKUEKF7LSLBKUYEH3TH25L4LSDTBOTFBFRLKIPF3PL2VDCZJ`
- Wasm hash: `6b4e87e6dc1e416406eaec9e6da92daffbc04816cef8078370a41db54b2ef94d`
- Spec: 2 functions read (`amount`, `deposit`).
- Result: 0 findings. Exit status 0.

Offline and source options, run on 27 December 2026 against the Wasm built from the same fixture source:

- `bellcheck chain --wasm fixtures/target/wasm32v1-none/release/bell002_broken.wasm --source fixtures --fail-on warn --rpc-url http://127.0.0.1:1` gives 1 warning, `BELL002C`, at `contracts/bell002_broken/src/lib.rs:18`, exit status 1. The run made no network call.
- `bellcheck chain CDLZFC3SYJYDZT7K67VZ75HPJVIEUVNIXF47ZG2FB2RMQQVU2HHGCYSC` (the testnet native Stellar Asset Contract) stops with: `contract CDLZFC3SYJYDZT7K67VZ75HPJVIEUVNIXF47ZG2FB2RMQQVU2HHGCYSC uses the built-in Stellar Asset Contract; there is no Wasm spec to check`, exit status 3.

Notes: BELL003 and BELL004 were added after the first evidence run on the same day. Neither has an on-chain fixture. External executable reference resolution was checked on testnet in EV-003.

## EV-003 CAP-85 external executable reference check

Run on 27 December 2026 on Stellar testnet with `./scripts/deploy-fixtures.sh`. The `external_ref_owner` fixture stores a Wasm hash in its persistent `ExecutableTag` entry, then deploys a child contract with `ContractExecutable::ExternalRef` that points at the owner and tag. `bellcheck chain` followed the reference to the Wasm hash and read the child's spec.

### Fixture and transactions

- Wasm hash of `fixtures/contracts/bell002_broken`: `9034971ce5d5ab0f1c7911bad18b058e6eafb3cd179efd5098689d9dcbab0bff`. The script's upload call found it already installed from EV-002 and printed `Skipping install because wasm already installed`.
- Owner contract (`external_ref_owner`): `CDGIXOYFDFZQTU3U42IDHYOPJ6XZ37NEXMYUHY7WUNMISQIVUGF3NAJU`
  - Wasm hash: `5696ba44897bbf44ac9513ceb630adca7180f50b13260c45b1bcdca25562a3d3`
  - Upload transaction hash: `10e178e767c30a8c02c8334453dd99858aac65ab9e4a217e2b46359dcaca3d6a`
  - Explorer: https://stellar.expert/explorer/testnet/tx/10e178e767c30a8c02c8334453dd99858aac65ab9e4a217e2b46359dcaca3d6a
  - Deploy transaction hash: `8287b1728791163a240c1f12c97a5ad90045a8da51c56110bc101c10d4e73139`
  - Explorer: https://stellar.expert/explorer/testnet/tx/8287b1728791163a240c1f12c97a5ad90045a8da51c56110bc101c10d4e73139
- `publish` call on the owner (`tag bell002_broken`, Wasm hash `9034971ce5d5ab0f1c7911bad18b058e6eafb3cd179efd5098689d9dcbab0bff`):
  - Transaction hash: `c7d4c10f6da05585cc08de6e85f128166f0b691e9af66cc8daf9aced93dd651d`
  - Explorer: https://stellar.expert/explorer/testnet/tx/c7d4c10f6da05585cc08de6e85f128166f0b691e9af66cc8daf9aced93dd651d
- `deploy` call on the owner (`tag bell002_broken`):
  - Child contract ID returned: `CDB42ZTV7633RRNFLIAVGM5NHWXGPNSVY7TCDTTHEFEBCC23Q56ABH2C`
  - Transaction hash: `8a43652610185c097f61f0e5f864c498551565c36a3df474930570f9cf650e63`
  - Explorer: https://stellar.expert/explorer/testnet/tx/8a43652610185c097f61f0e5f864c498551565c36a3df474930570f9cf650e63
- Control call on the child (`deposit --to GBCYC65LVL4O6FJG567MQB3OPIEL5AR5TONCKUB6AMDMI7A6PEK22MI6 --amount 100`):
  - Transaction hash: `c9ed3d95a1c5c94fe277312e3347d9755903707ef9863d5ebeadca961306a563`
  - Explorer: https://stellar.expert/explorer/testnet/tx/c9ed3d95a1c5c94fe277312e3347d9755903707ef9863d5ebeadca961306a563
  - Result: `Success`, exit status 0. The child runs the referenced `bell002_broken` Wasm.

### BELL002C check on the ExternalRef child

- Command: `bellcheck chain CDB42ZTV7633RRNFLIAVGM5NHWXGPNSVY7TCDTTHEFEBCC23Q56ABH2C --source fixtures --fail-on warn`
- Report notes:
  - `Executable: ExternalRef from owner CDGIXOYFDFZQTU3U42IDHYOPJ6XZ37NEXMYUHY7WUNMISQIVUGF3NAJU`
  - `Wasm hash: 9034971ce5d5ab0f1c7911bad18b058e6eafb3cd179efd5098689d9dcbab0bff`
  - `BELL002C: read 2 function(s) from the contract spec`
- Result: 1 warning, `BELL002C`, for `deposit` taking `to` as a plain `Address`, at `contracts/bell002_broken/src/lib.rs:18`. Exit status 1.
- The same command without `--source` gives the same 1 warning with no file line.
- Control check on the owner: `bellcheck chain CDGIXOYFDFZQTU3U42IDHYOPJ6XZ37NEXMYUHY7WUNMISQIVUGF3NAJU` reads 2 functions, reports `Executable: Wasm`, Wasm hash `5696ba44897bbf44ac9513ceb630adca7180f50b13260c45b1bcdca25562a3d3`, and gives 0 findings, exit status 0.

## Note for the deploy script

In the first run, the script printed `W` addresses in lower case. stellar-cli read a lower-case `w...` string as a key alias and failed with `address alias 'w...' not found`, before any network call. The script now prints upper-case `W` addresses, and the entries above are from the run after that fix.
