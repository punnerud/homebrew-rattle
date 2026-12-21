# Rattle for macOS

[![Install Rattle](https://github.com/punnerud/homebrew-rattle/actions/workflows/install.yml/badge.svg)](https://github.com/punnerud/homebrew-rattle/actions/workflows/install.yml)

Install the [community macOS port of Anthropic’s Rattle](https://github.com/punnerud/rattle-macos)
on Apple Silicon (M1 or newer). You need Homebrew, macOS 13 or later, Python 3
and Xcode Command Line Tools.

```sh
brew install punnerud/rattle/rattle-macos
rattle --help
```

This tap packages the [December 20 research preview](https://github.com/punnerud/rattle-macos/releases/tag/rattle-native-aarch64-macos-2026-12-20).
It downloads the prebuilt compiler, standard library and matching source archive.
Homebrew verifies all three downloads. You can build programs without cloning the repo.

## Run your first program

In a new directory, run

```sh
mkdir -p src
cat > src/main.rt <<'RT'
#[unconfined]
fn main() -> u8 {
    println!("Hello from Rattle");
    0
}
RT
echo 'hello src/main.rt std' > app.crates
rattle-mac app.crates -o hello
./hello
```

Use `rattle-mac app.crates --prove -o checked` to check the program’s MIR.
The first proof checks the library too and can take several minutes and several GB
of disk space. The native backend, linker and runtime remain trusted.
Only build trusted code. This preview is experimental.

## Manage the package

After installation, `rattle-macos` and its alias `rattle` refer to the same formula.
Use the full name if another tap has a package with the same name.

```sh
brew test rattle-macos
brew upgrade rattle-macos
brew uninstall rattle-macos
```

The installed commands are `rattle` (compiler) and `rattle-mac` (build wrapper).
