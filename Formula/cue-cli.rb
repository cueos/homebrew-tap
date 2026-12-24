class CueCli < Formula
  desc "Terminal product for Cue OS"
  homepage "https://cueos.ai"
  url "https://cueosai.sfo3.digitaloceanspaces.com/cue-cli/beta/2026.12.23-21.tgz"
  sha256 "88e1126b1ba560119210f797d486fed71b4c9a5bec4a867204ede9b424334b58"

  depends_on arch: :arm64
  depends_on :macos
  depends_on "node@24"

  conflicts_with "cue", because: "both install a cue executable"

  def install
    libexec.install Dir["*"]

    # Cue CLI's own updater would install a second copy under ~/.cue that this
    # command never runs. Send `cue update` to Homebrew instead. Run the stable
    # opt path, so a manager started from it, and its login service, still
    # find Cue CLI after an upgrade removes this version's folder.
    (bin/"cue").write <<~SH
      #!/bin/bash
      if [ "$1" = "update" ]; then
        printf '%s\n' 'Update this installation with: brew upgrade cueos/tap/cue-cli' >&2
        exit 1
      fi
      PATH="#{formula_opt_bin("node@24")}:$PATH" exec "#{opt_libexec}/bin/cue.js" "$@"
    SH
    chmod 0755, bin/"cue"
  end

  def caveats
    <<~EOS
      Start with: cue onboard
      Update with: brew upgrade cueos/tap/cue-cli
      If your Cues are running, move them to the new version:
        cue -m restart --daemon --wait

      This formula packages the Cue CLI beta release for Apple Silicon Macs.
    EOS
  end

  test do
    ENV["CUE_CONFIG_DIR"] = testpath/"config"
    assert_match "0.0.1", shell_output("#{bin}/cue --version")

    catalog = JSON.parse(shell_output("#{bin}/cue commands --json"))
    commands = catalog.fetch("commands").map { |command| command.fetch("name") }
    %w[run image web weather].each { |command| assert_includes commands, command }

    result = JSON.parse(shell_output("#{bin}/cue run 'Homebrew installation check' --dry-run --force-new --json"))
    assert_equal true, result.fetch("ok")
    assert_equal true, result.fetch("dryRun")
    assert_equal false, result.fetch("modelRequestSent")

    assert_match "brew upgrade cueos/tap/cue-cli", shell_output("#{bin}/cue update 2>&1", 1)
  end
end
