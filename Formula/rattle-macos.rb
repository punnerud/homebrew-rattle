# SPDX-License-Identifier: Apache-2.0
class RattleMacos < Formula
  desc "Rust-like language with contracts checked by AnTT"
  homepage "https://github.com/punnerud/rattle-macos"
  url "https://github.com/punnerud/rattle-macos/archive/07a12b43d647f6d9bffb1625e9fc3f532fa7367e.tar.gz"
  version "2026.12.20"
  sha256 "451cb6bf814df1dfde9a27ff4f40e99ed15207f668a56880b17c82cbd1d38123"
  license "Apache-2.0"
  revision 2

  depends_on arch: :arm64
  depends_on "bash"
  depends_on macos: :ventura
  depends_on "python@3.15"

  resource "compiler" do
    url "https://github.com/punnerud/rattle-macos/releases/download/rattle-native-aarch64-macos-2026-12-20/rattle-aarch64-macos", using: :nounzip
    sha256 "5b3a72f703b4e45b33d2905344ba993d4a5e89c6a2ac9516c8640ddf89dd7e9d"
  end

  resource "stdlib" do
    url "https://github.com/punnerud/rattle-macos/releases/download/rattle-native-aarch64-macos-2026-12-20/rattle-lib-aarch64-macos.tar.gz"
    sha256 "c92329511aea83e013bb29372e4641d89cae61e0d5071bd600dfa579e739a7e3"
  end

  def install
    resource("compiler").stage { bin.install "rattle-aarch64-macos" => "rattle" }
    resource("stdlib").stage { (share/"rattle/rattle-lib-aarch64-macos").install Dir["*"] }
    libexec.install "x86-model"
    (libexec/"antt").install "antt/lib", "antt/port", "antt/third_party"
    (libexec/"rattle").install "rattle/library", "rattle/logic", "rattle/bazel", "rattle/antt", "rattle/third_party"
    (libexec/"rattle/compiler/backend/runtime").install "rattle/compiler/backend/runtime/darwin"
    (libexec/"rattle/tools").install "rattle/tools/rattle-mac", "rattle/tools/prove"
    (libexec/"rattle/tools/arm64-port").install "rattle/tools/arm64-port/W6.3"
    (bin/"rattle-mac").write <<~SH
      #!#{formula_opt_bin("bash")}/bash
      set -euo pipefail
      export RATTLE_BIN="#{opt_bin}/rattle"
      if [[ $# == 0 || "$1" == --help ]]; then
        echo "usage: rattle-mac main.rt -o hello"
        echo "       rattle-mac app.crates [--prove] -o hello"
        exit 0
      fi
      if [[ "$1" != *.rt ]]; then
        export PATH="#{formula_opt_bin("python@3.15")}:$PATH"
        exec "#{formula_opt_bin("bash")}/bash" "#{opt_libexec}/rattle/tools/rattle-mac/build.sh" "$@"
      fi
      if [[ $# != 3 || "$2" != -o || ! -f "$1" || "$1" -ef "$3" ]]; then
        echo "usage: rattle-mac main.rt -o hello" >&2
        exit 2
      fi
      bundle="#{opt_share}/rattle/rattle-lib-aarch64-macos"
      work=$(mktemp -d)
      trap 'rm -rf "$work"' EXIT
      flags=(--library-crates core,os,access,heap,global,alloc,std --target aarch64-macos --crate-name app)
      deps=()
      objs=()
      for name in core os access global alloc heap std; do
        deps+=(--interface "$bundle/crates/$name/"*/"$name.interface")
        deps+=(--codegen-interface "$bundle/crates/$name/"*/"$name.codegen-interface")
        objs+=("$bundle/crates/$name/"*/"$name.object")
      done
      "$RATTLE_BIN" object "${flags[@]}" --baseline --output "$work/app.object" "${deps[@]}" "$1"
      "$RATTLE_BIN" link "${flags[@]}" --unproved --output "$3" --executable \\
        --native-object "$bundle"/mac-*/shim.o --native-object "$bundle"/mac-*/threads.o \\
        "${objs[@]}" "$work/app.object"
    SH
  end

  test do
    assert_match "usage: rattle", shell_output("#{bin}/rattle --help")
    assert_path_exists share/"rattle/rattle-lib-aarch64-macos/MANIFEST.json"
    assert_path_exists libexec/"rattle/antt/lib/src/Logic.antt"
    (testpath/"app.crates").write "hello main.rt std\n"
    (testpath/"main.rt").write <<~EOS
      #[unconfined]
      fn main() -> u8 {
          println!("Hello from Rattle");
          0
      }
    EOS
    system bin/"rattle-mac", "main.rt", "-o", "single"
    assert_equal "Hello from Rattle", shell_output("./single").strip
    ENV["RATTLE_STORE"] = testpath/"store"
    system bin/"rattle-mac", "app.crates", "-o", "hello"
    assert_equal "Hello from Rattle", shell_output("./hello").strip
  end
end
