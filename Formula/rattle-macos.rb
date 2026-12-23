# SPDX-License-Identifier: Apache-2.0
class RattleMacos < Formula
  desc "Rust-like language with contracts checked by AnTT"
  homepage "https://github.com/punnerud/rattle-mpe"
  url "https://github.com/punnerud/rattle-mpe/archive/a9acb0767559fa3804ef01b3145fdc84f64cd443.tar.gz"
  version "2026.12.23.2"
  sha256 "2f2a123c8509bd71a35974a7586e020bbfaa06a39bf6085de0968bf913e8973d"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on "bash"
  depends_on macos: :ventura
  depends_on "python@3.15"

  resource "compiler" do
    url "https://github.com/punnerud/rattle-mpe/releases/download/rattle-native-aarch64-macos-2026-12-23b/rattle-aarch64-macos", using: :nounzip
    sha256 "ec671f251a64b88b8032990c7ecc8b6caeb89db20fb87b4fe6cd353f01ab75ff"
  end

  resource "stdlib" do
    url "https://github.com/punnerud/rattle-mpe/releases/download/rattle-native-aarch64-macos-2026-12-23b/rattle-lib-aarch64-macos.tar.gz"
    sha256 "5cbf70b9d43240db20a1ffc5356944fa03dac8cbea95c91eaeb176bcb22918b0"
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
    # Experimental: rattle-live and rattle-trace. The graph's files compare the edits of several sessions.
    (libexec/"rattle/tools/trace-back").install Dir["rattle/tools/trace-back/*.{py,html,js}"]
    (libexec/"rattle/tools/trace-back").install "rattle/tools/trace-back/traceable"
    (libexec/"rattle/tools/trace-back").install "rattle/tools/trace-back/template"
    %w[extract graphlib merge_check regions].each do |name|
      (libexec/"rattle/tools/arm64-port/graph").install "rattle/tools/arm64-port/graph/#{name}.py"
    end
    %w[live trace].each do |name|
      (bin/"rattle-#{name}").write <<~SH
        #!#{formula_opt_bin("bash")}/bash
        export RATTLE_BIN="#{opt_bin}/rattle"
        export PATH="#{formula_opt_bin("bash")}:#{formula_opt_bin("python@3.15")}:$PATH"
        exec "#{formula_opt_bin("python@3.15")}/python3.15" -B "#{opt_libexec}/rattle/tools/trace-back/cli.py" #{name} "$@"
      SH
    end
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
    # Programs run in macOS's sandbox, which can't start inside Homebrew's. So this only makes one.
    system bin/"rattle-live", "new", "counter"
    assert_path_exists testpath/"counter/traceable/src/serve.rs"
    assert_match "usage: rattle-trace", shell_output("#{bin}/rattle-trace --help")
  end
end
