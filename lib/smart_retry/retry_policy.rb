# frozen_string_literal: true

module SmartRetry
  class RetryPolicy
    def initialize(
      max_attempts:,
      base_delay: 0.1,
      max_delay: 5,
      backoff: :exponential,
      retry_on: [StandardError],
      jitter: :none,
      sleep_fn: ->(seconds) { sleep(seconds) }
    )
      @max_attempts = max_attempts
      @base_delay = base_delay
      @max_delay = max_delay
      @backoff = backoff
      @retry_on = Array(retry_on)
      @jitter = jitter
      @sleep_fn = sleep_fn
    end

    def call
      attempts = 0

      begin
        attempts += 1
        yield
      rescue StandardError => e
        raise e unless retryable?(e)
        raise e if attempts >= @max_attempts

        delay = compute_delay(attempts)
        delay = apply_jitter(delay)
        @sleep_fn.call(delay)
        retry
      end
    end

    private

    def retryable?(error)
      @retry_on.any? { |klass| error.is_a?(klass) }
    end

    def apply_jitter(delay)
      case @jitter
      when :full
        rand(0.0..delay)
      when :equal
        (delay / 2) + rand(0.0..(delay / 2))
      else
        delay
      end
    end

    def compute_delay(attempt)
      delay =
        case @backoff
        when :exponential
          @base_delay * (2**(attempt - 1))
        when :linear
          @base_delay * attempt
        else
          @base_delay
        end

      [delay, @max_delay].min
    end
  end
end
