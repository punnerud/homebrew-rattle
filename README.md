# Rattle for macOS

[![Install Rattle](https://github.com/punnerud/homebrew-rattle/actions/workflows/install.yml/badge.svg)](https://github.com/punnerud/homebrew-rattle/actions/workflows/install.yml)

Install [Rattle MPE, an independent project built on Anthropic’s Rattle](https://github.com/punnerud/rattle-mpe)
on Apple Silicon (M1 or newer). You need Homebrew, macOS 13 or later
and Xcode Command Line Tools. Homebrew handles Bash and Python for you.

```sh
brew install punnerud/rattle/rattle-macos
rattle --help
```

This tap packages the [second December 23 research preview](https://github.com/punnerud/rattle-mpe/releases/tag/rattle-native-aarch64-macos-2026-12-23b).
It downloads the prebuilt compiler, standard library and matching source archive.
Homebrew verifies all three downloads. You can build programs without cloning the repo.

## Run your first program

In a new directory, run

```sh
cat > hello.rt <<'RT'
#[unconfined]
fn main() -> u8 {
    println!("Hello from Rattle");
    0
}
RT
rattle-mac hello.rt -o hello
./hello
```

This uses the prebuilt standard library and Rattle's native linker. It is an unproved
baseline build. Single-file builds use no Python. For a project with a manifest or proofs, use

```sh
mkdir -p src
cp hello.rt src/main.rt
echo 'hello src/main.rt std' > app.crates
rattle-mac app.crates --prove -o checked
./checked
```

This checks the program’s MIR.
The first proof checks the library too and can take several minutes and several GB
of disk space. The native backend, linker and runtime remain trusted.
Only build trusted code. This preview is experimental.

## Change a program while it runs

```sh
rattle-live new counter
cd counter
rattle-live
```

Open the address that it prints, change `STEP` in `app/src/main.rs` and save. The new code takes over, and the count is kept.
Press **Mark** and click something on the page, and `rattle-trace` gives the line behind it.
Both are experimental development tools, for programs with the crate `traceable`. Saving a file runs its code.
[More, and their limits](https://github.com/punnerud/rattle-mpe/blob/main/rattle/tools/trace-back/README.md#write-your-own-program).

## Manage the package

After installation, `rattle-macos` and its aliases `rattle-mpe` and `rattle` refer to the same formula.
Use the full name if another tap has a package with the same name.

```sh
brew test rattle-macos
brew upgrade rattle-macos
brew uninstall rattle-macos
```

The installed commands are `rattle` (compiler), `rattle-mac` (build wrapper), and the experimental
`rattle-live` and `rattle-trace`.
