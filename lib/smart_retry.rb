# frozen_string_literal: true

require_relative "smart_retry/version"
require_relative "smart_retry/config"
require_relative "smart_retry/service_registry"
require_relative "smart_retry/retry_policy"
require_relative "smart_retry/circuit_breaker"
require_relative "smart_retry/notifier"
require_relative "smart_retry/errors"

module SmartRetry
  class << self
    def configure
      yield(config)
    end

    def config
      @config ||= Config.new
    end

    def call(service, &block)
      ServiceRegistry.fetch(service).call(&block)
    end

    def subscribe(&block)
      Notifier.subscribe(&block)
    end
  end
end
