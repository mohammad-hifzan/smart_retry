# frozen_string_literal: true

require "timeout"

module SmartRetry
  class TimeoutError < StandardError; end

  class TimeoutPolicy
    def initialize(timeout:)
      @timeout = timeout
    end

    def call
      Timeout.timeout(@timeout, TimeoutError) do
        yield
      end
    end
  end
end
