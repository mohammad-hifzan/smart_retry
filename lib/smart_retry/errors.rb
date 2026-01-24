# frozen_string_literal: true

module SmartRetry
  class Error < StandardError; end
  class CircuitOpenError < Error; end
  class MaxRetriesExceededError < Error; end
  class ConfigurationError < Error; end
end
