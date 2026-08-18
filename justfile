# Darkside: synthetic Zcash chains over the lightwalletd surface

default:
    @just --list

# Workspace compiles, every feature (darkside's `experimental` included)
check:
    cargo check --workspace --all-targets --all-features

# Offline test suite: unit tests + the deterministic chain/scenario tests
test:
    cargo nextest run --workspace --all-features

# Clippy across the workspace, all targets and features
lint:
    cargo clippy --workspace --all-targets --all-features

# Format the tree
fmt:
    cargo fmt --all

# Line/region coverage over the offline suite. Extra args pass through,
# e.g. `just coverage --html --open` for annotated source.
coverage *args='':
    cargo llvm-cov nextest --workspace --all-features {{args}}
