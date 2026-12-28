# frozen_string_literal: true

require_relative "lib/spin_memo"

Gem::Specification.new do |spec|
  spec.name = "spin-memo"
  spec.version = SpinMemo::VERSION
  spec.authors = ["SpinMemo contributors"]
  spec.summary = "Bounded in-process caches for CRuby and Spinel"
  spec.description = "Small, bounded, thread-safe caches kept in the process's memory. " \
                     "No dependencies. Compiles natively with Spinel."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-memo"
  spec.metadata = { "changelog_uri" => "https://github.com/rubyspins/spin-memo/blob/main/CHANGELOG.md",
                   "source_code_uri" => "https://github.com/rubyspins/spin-memo",
"rubygems_mfa_required" => "true" }
  spec.required_ruby_version = ">= 3.2"

  # Explicit file list works before the first git commit and ships both require spellings.
  spec.files = [
    "CHANGELOG.md",
    "LICENSE",
    "README.md",
    "spin.toml",
    "spin-memo.rb",
    "spin_memo.rb",
    *Dir.glob("lib/**/*.rb", base: __dir__).sort,
    *Dir.glob("sig/**/*.rbs", base: __dir__).sort
  ].uniq
  spec.require_paths = ["lib"]
  # rbs -I sig validate checks the signatures in sig/ (bin/verify runs it).
  spec.add_development_dependency "rbs", ">= 3.4", "< 5"
end
