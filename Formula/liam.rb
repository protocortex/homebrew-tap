class Liam < Formula
  desc "Bi-temporal memory for AI agents, served over MCP"
  homepage "https://github.com/protocortex/liam"
  # The stable tarball is the release's prebuilt Apple Silicon netinstall
  # archive (liamd and liam). Do not edit
  # the url or sha256 by hand: .github/scripts/bump-formula.sh writes them from
  # the release's SHA256SUMS.
  url "https://github.com/protocortex/liam/releases/download/v0.2.0/liam-v0.2.0-aarch64-apple-darwin-netinstall.tar.gz"
  sha256 "d18635352d09b0bb1945baa4b7605d3c7b7445039c4e5296c2d26c4a7a3714df"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_releases
    regex(/^v(\d+(?:\.\d+)+)$/i)
  end

  # fastembed pulls in the ort crate, which downloads the ONNX Runtime library
  # while it builds, so a HEAD build needs network access. No C toolchain beyond
  # the macOS command line tools is required.
  head do
    url "https://github.com/protocortex/liam.git", branch: "main"

    depends_on "rust" => :build
  end

  depends_on arch: :arm64
  depends_on :macos

  def install
    if build.head?
      system "cargo", "install", *std_cargo_args(path: "crates/daemon")
    else
      bin.install "liamd", "liam"
    end
  end

  def caveats
    text = <<~EOS
      Run `liam setup` to finish. It prepares ~/.liam, the key and the background
      job, and adds the Claude Code plugin when `claude` is installed. liam runs
      without an embedding model by default. `liam setup --with-model` downloads
      the arctic model and turns it on.

      Upgrading from v0.1? Run `liam setup` once. It keeps the arctic model for a
      store built with it.

      `liam uninstall` removes liam but keeps your data.
      `liam uninstall --purge` removes everything, including the key.

      Run one of them before `brew uninstall liam`: an MCP client that starts
      `liamd proxy` sets liam up again.
    EOS
    # A HEAD build has no release, so it gets no release notes link.
    return text if build.head?

    text + "\nRelease notes: https://github.com/protocortex/liam/releases/tag/v#{version}\n"
  end

  test do
    assert_match "liamd", shell_output("#{bin}/liamd --version")
    assert_match "liam", shell_output("#{bin}/liam --version")
    unless build.head?
      assert_match version.to_s, shell_output("#{bin}/liamd --version")
      assert_match version.to_s, shell_output("#{bin}/liam --version")
    end
    assert_match "serve", shell_output("#{bin}/liamd --help")
    liam_help = shell_output("#{bin}/liam --help")
    assert_match "setup", liam_help
    assert_match "uninstall", liam_help

    # MCP initialize round trip over stdio. The mock embedder keeps it free of
    # model downloads, and the store lives in the test's temp directory. Stdio
    # mode never runs automatic setup, only `liamd proxy` does. The key comes
    # from a file because a CI runner cannot read the login keychain.
    key_file = testpath/"liam.key"
    key_file.binwrite(Random.bytes(32))
    key_file.chmod(0600)
    (testpath/"liam.toml").write <<~TOML
      database_path = "#{testpath}/liam.db"
      [embedder]
      provider = "mock"
      [encryption]
      master_key = "file"
      key_file = "#{key_file}"
    TOML
    request = {
      jsonrpc: "2.0",
      id:      1,
      method:  "initialize",
      params:  {
        protocolVersion: "2025-06-18",
        capabilities:    {},
        clientInfo:      { name: "brew-test", version: "0" },
      },
    }.to_json
    output = pipe_output("#{bin}/liamd --config #{testpath}/liam.toml", "#{request}\n", 0)
    response = JSON.parse(output.lines.first)
    assert_equal 1, response["id"]
    assert_predicate response.dig("result", "serverInfo", "name"), :present?
  end
end
