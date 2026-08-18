# Darkside is a driven library core, not a stage-then-apply gRPC control plane

Upstream darkside is controlled entirely through a gRPC control API built on a
two-phase staging model: `StageBlocks*` and `StageTransactions*` fill a buffer,
`ApplyStaged` reveals it up to a height, and applying is also what triggers a
reorg. We took the opposite shape. Darkside is a Rust library whose core
(`darkside-chain`) is driven directly, the Declaration language is a front-end
that lowers onto that core, and the first-class consumer is a wallet test
harness that embeds darkside in the same process. There is no staging buffer
and no apply step. A scheduled mempool entry, the Replay point, and the Driver
are our answer to "assemble a future, reveal it later."

The consumer that sets the shape is an in-process Rust wallet test harness. It
authors its world declaratively or through `fund`/`send`/`mine`, hands the
wallet-under-test in-process `IndexerClient` and identity-client impls that read
straight from the fabricated chain with no socket, advances the chain
synchronously and drives the wallet's one-shot catch-up sync to completion, then
asserts the wallet against Ground truth read as typed Rust values. Control is
Rust method calls, not gRPC. The gRPC we serve is the wallet-facing
CompactTxStreamer surface, never a control plane.

The stage-then-apply model exists upstream because upstream stages real blocks
it downloads. Our chain is fabricated from a Declaration over an empty
prehistory (ADR-0002), so there is nothing to stage: authoring is the natural
control surface. A test that would choreograph `StageBlocks` /
`StageTransactions` / `ApplyStaged` instead calls `fund`/`send`/`mine` and reads
Ground truth as values, in one process, deterministically.

## Considered Options

- **Port upstream's stage-then-apply gRPC control API.** Rejected: it assumes
  staged real blocks, which the fabricated-chain model (ADR-0002) does not have,
  and it forces an imperative client/server dance for a world we author
  declaratively. The staging buffer buys nothing once blocks are computed on
  demand rather than downloaded.
- **Keep the wallet-under-test on a real socket only.** Rejected as the default:
  binding TCP ports per test is slow and flaky, and it discards the one
  advantage of embedding. Real-socket and in-memory-pipe transports stay
  available, but the blessed path is the no-socket in-process client.
- **Expose only the low-level `Darkside` handle, no facade.** Rejected: the
  first-class consumer is a test author, and `with_chain` closures plus a manual
  fork-then-serve read badly in a test. A thin facade over the handle is the
  paved path, with the raw handle kept as the escape hatch.
- **Read submissions off the mempool.** Rejected: mempool entries are transient,
  drained on mine and evicted on expiry or conflict, and a test asserts on a
  submission after mining it. A durable Submission log is the record. The mempool
  stays the pending-state view.

## Consequences

Three new in-process surfaces: a `DarksideIdentityClient` (send, mempool, taddr)
matching the existing `DarksideIndexerClient`, a harness facade with drive verbs
and typed Ground-truth reads, and a Submission log populated at submit time. The
direct `IndexerClient` range must honor the same pool filter as the wire
(shielded-only default) so a direct-path test cannot pass where a socket test
would fail.

Control stays Rust in-process or the loopback HTTP surface, never a staging API,
and the gRPC surface stays purely wallet-facing. Reorg stays `fork_at` plus a
serve-swap, exposed ergonomically as `reorg(depth)`, with no staged-reorg apply.

Anyone arriving from upstream darkside will look for `StageBlocks` and
`ApplyStaged` and not find them. This ADR is why. The equivalent capability is
to author a Declaration or call the Rust API, then advance.
