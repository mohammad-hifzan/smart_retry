# frozen_string_literal: true

require 'timeout'

module SmartRetry
  class TimeoutError < StandardError; end

  class TimeoutPolicy
    def initialize(timeout:)
      @timeout = timeout
    end

    def call(&block)
      Timeout.timeout(@timeout, TimeoutError, &block)
    end
  end
end
