# frozen_string_literal: true

module SmartRetry
  class ServiceRegistry
    def self.fetch(name)
      Service.new(name)
    end
  end
end
