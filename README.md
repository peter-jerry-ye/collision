# Collision

A MoonBit quadtree demo for [WASM-4](https://wasm4.org/). Watch 140 objects move across a 160 × 160 screen. Each advances up to five pixels per frame and turns clockwise when blocked. The initial layout uses a fixed seed. No input is required.

## Check and test

From the repository root, with a current MoonBit toolchain (tested with `moonc v1.0.0-rc2`, December 2026):

```sh
moon update
moon check --target wasm,wasm-gc --deny-warn
moon test --target wasm-gc --deny-warn
moon test src/lib --target wasm --deny-warn
```

The cartridge uses [moonbitlang/wasm4](https://mooncakes.io/docs/moonbitlang/wasm4) 0.3.0 from Mooncakes.

The default build target is `wasm` for WASM-4. Use `wasm-gc` to run the full suite headlessly, including the 30-frame simulation. The library tests also run on `wasm` and compare indexed searches with a linear scan, exercise split boundaries and deletion, and check directional clearance.

## Run the cartridge

Install Node.js and pnpm, then run:

```sh
pnpm install --frozen-lockfile
moon build --release
pnpm exec w4 run _build/wasm/release/build/main/main.wasm
```

Use `moon build --release -w` in a second terminal to rebuild on edits. The cartridge imports the console's memory and drawing functions directly; it is not a standalone WASI program.

## How the index works

- `src/lib` uses inclusive pixel coordinates. A rectangle from `(0, 0)` through `(8, 8)` spans nine pixels on each axis. Touching at one shared pixel counts as an intersection.
- `QuadTree::new(bounds)` starts empty. `insert` and `delete` return new trees; retain the result. A split puts each entry into one child or keeps it at the parent if it crosses a dividing line. A thin region remains a leaf.
- `search(rect)` returns an immutable `moonbitlang/core/list` list of intersecting entries. Result order is unspecified. Use `.is_empty()` or `.iter()` rather than matching the legacy `Nil` constructor.
- `ahead(direction, distance, object)` assumes non-overlapping entries and a nonnegative distance. It excludes the object itself and returns `(blocker, free_pixels)` pairs. Adjacent entries have zero clearance. Use the smallest clearance, capped by the screen edge and desired speed.
- Delete an entry using its **old bounds** before inserting its moved version. The demo updates the index after every move so later queries see earlier moves in the same frame.

See `src/lib/quadtree_test.mbt` for concrete queries and `src/main/main.mbt` for the simulation loop.
