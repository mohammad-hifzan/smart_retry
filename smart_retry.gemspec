# frozen_string_literal: true

require_relative 'lib/smart_retry/version'

Gem::Specification.new do |spec|
  spec.name = 'smart_retry'
  spec.version = SmartRetry::VERSION
  spec.authors = ['Mohammad Hifzan']
  spec.email = ['hifzan743@gmail.com']

  spec.summary = 'Smart retry and circuit breaker for Ruby and Rails'
  spec.description = 'SmartRetry provides configurable retry policies with exponential ' \
                     'backoff and a circuit breaker to protect Ruby and Rails applications ' \
                     'from unreliable external services.'
  spec.homepage = 'https://gitlab.com/Hifzan/smart_retry.git'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2.0'

  # spec.metadata["allowed_push_host"] = "TODO: Set to your gem server 'https://example.com'"
  spec.metadata['homepage_uri'] = 'https://gitlab.com/Hifzan/smart_retry.git'
  spec.metadata['source_code_uri'] = 'https://gitlab.com/Hifzan/smart_retry.git'
  spec.metadata['changelog_uri'] = 'https://gitlab.com/Hifzan/smart_retry.git/-/blob/main/CHANGELOG.md'
  spec.metadata['rubygems_mfa_required'] = 'true'

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .gitlab-ci.yml .rubocop.yml])
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  # Uncomment to register a new dependency of your gem
  # spec.add_dependency "example-gem", "~> 1.0"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
