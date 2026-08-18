# Darkside

A deterministic synthetic Zcash chain served over the lightwalletd gRPC
surface, on both protocol variants, CANONICAL
([`zcash/lightwallet-protocol`](https://github.com/zcash/lightwallet-protocol))
and CROSSLINK. A wallet pointed at darkside syncs against a fabricated history
exactly as it would against a real indexer. The chain core reads no clock and
touches no network: live and scenario drivers decide when it advances, and a
transaction fabricator authors real notes with dummy proofs that nothing
verifies.

> **Status: heavily experimental, heavy LLM-authored code right now.** Treat
> this repo as a moving target that can change or break without notice.

## Layout

The two proto-binding crates and the client core darkside reuses stay in the
sibling [`lightwallet-tools`](https://github.com/auzum197/lightwallet-tools)
repo:
[`core`](https://github.com/auzum197/lightwallet-tools/tree/main/crates/core),
[`canonical`](https://github.com/auzum197/lightwallet-tools/tree/main/crates/canonical),
and
[`crosslink`](https://github.com/auzum197/lightwallet-tools/tree/main/crates/crosslink).
`darkside-serve` depends on them by relative path, so keep the two repos side by
side under the same parent directory.

```mermaid
flowchart LR
  wallet["any light client<br/>(unmodified wallet)"]
  subgraph darkside["darkside process"]
    serve["darkside-serve<br/>CANONICAL + CROSSLINK surfaces"]
    chain["darkside-chain<br/>synthetic chain state"]
    driver["driver<br/>live / scenario"]
  end
  decl["*.decl<br/>declaration"]
  wallet ==>|"gRPC over TCP"| serve
  decl --> serve
  serve --> chain
  driver --> chain
```

## Crates

- [`darkside-chain`](crates/darkside-chain): a deterministic Zcash chain state machine with no network, clock, or I/O.
- [`darkside-decl`](crates/darkside-decl): parses authored `.decl` files into chains and scenarios.
- [`darkside-serve`](crates/darkside-serve): serves both variants' streamer surfaces over one darkside chain, plus the HTTP control surface and the live and scenario drivers.
- [`darkside`](crates/darkside): the `darkside` binary, a live network-flavored synthetic chain served over TCP.
- [`darkside-repl`](crates/darkside-repl): an interactive console that drives a running darkside (mine, fund, reorg, retime) over its control surface.

## Development

`just` lists the recipes. The main ones:

```
just check      # workspace + all features build
just test       # offline suite, unit tests + the in-memory harness
just lint       # clippy across the workspace
just coverage   # llvm-cov over the offline suite
```

Serve one of the authored declarations, live past its declared tip:

```
cargo run -p darkside -- serve utxo-ladder.decl --live
```

The load-bearing decisions live in [docs/adr/](docs/adr/). The domain
vocabulary is in [CONTEXT.md](CONTEXT.md).
