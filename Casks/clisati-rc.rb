# Clisati v1.0.0-rc.2 · Git 6139de00920f6e5a03ba39ddb8b5d50b281993c3
cask "clisati-rc" do
  version "1.0.0-rc.2"

  on_macos do
    on_arm do
      sha256 "dd7c963b3c7cb7a16575bb2f606290e7f798ebeb3700cd9b8499cd19182cd7e2"
      url "https://github.com/benabot/clisati/releases/download/v#{version}/clisati_v#{version}_darwin_arm64.tar.gz"
    end
    on_intel do
      sha256 "46a01b3bce5be1b17005c2cae697b55d4a46c19377bdd22c4131694f46b2d1fa"
      url "https://github.com/benabot/clisati/releases/download/v#{version}/clisati_v#{version}_darwin_amd64.tar.gz"
    end
  end

  on_linux do
    on_arm do
      sha256 "07974056f97fcbc72f6d8f89e1e173727e69a10fce9c77a410589bb5219493cc"
      url "https://github.com/benabot/clisati/releases/download/v#{version}/clisati_v#{version}_linux_arm64.tar.gz"
    end
    on_intel do
      sha256 "2d86e96c42cd6bbd375ebf66075e129486c8dc9a311724f70301aa5a02e2c6b2"
      url "https://github.com/benabot/clisati/releases/download/v#{version}/clisati_v#{version}_linux_amd64.tar.gz"
    end
  end

  name "Clisati"
  desc "Local terminal training"
  homepage "https://github.com/benabot/clisati"

  # Create without replacing; remove only a link to this staged archive.
  postflight_steps do
    symlink "clisati", "bin/clisati", target_base: :homebrew_prefix, remove_on_uninstall: true
  end
end
