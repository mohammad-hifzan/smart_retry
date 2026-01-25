# frozen_string_literal: true

require "monitor"
module SmartRetry
  class CircuitBreaker
    attr_reader :state, :failure_count

    def initialize(
      failure_threshold:,
      cooldown:,
      half_open_requests:,
      retry_policy: nil,
      timeout_policy: nil,
      clock: -> { Time.now }
    )
      @failure_threshold = failure_threshold
      @cooldown = cooldown
      @half_open_requests = half_open_requests
      @retry_policy = retry_policy
      @timeout_policy = timeout_policy  
      @clock = clock

      @state = :closed
      @failure_count = 0
      @opened_at = nil
      @half_open_attempts = 0

      @lock = Monitor.new
    end

    def call(&block)
      # ---------
      # Phase 1: permission + state transition
      # ---------
      @lock.synchronize do
        transition_if_needed
        enforce_call_permission
      end

      # ---------
      # Phase 2: execute user code (NO LOCK)
      # ---------
      result = execute(&block)

      result
    end

    def open? = @state == :open
    def closed? = @state == :closed
    def half_open? = @state == :half_open


    private

    # -------------------------
    # State transitions
    # -------------------------

    def transition_if_needed
      return unless @state == :open
      return unless cooldown_elapsed?

      @state = :half_open
      @half_open_attempts = 0
    end

    # -------------------------
    # Permission checks
    # -------------------------

    def enforce_call_permission
      case @state
      when :open
        raise CircuitOpenError
      when :half_open
        if @half_open_attempts >= @half_open_requests
          raise CircuitOpenError
        end
        @half_open_attempts += 1
      end
    end

    # -------------------------
    # Execution
    # -------------------------

    def execute(&block)
      wrapped = block
      wrapped = wrap_with_timeout(wrapped)
      wrapped = wrap_with_retry(wrapped)
      
      wrapped.call.tap { on_success }
    rescue => e
      on_failure
      raise e
    end

    # -------------------------
    # Call results
    # -------------------------

    def on_success
      @lock.synchronize do
        case @state
        when :half_open
          close_circuit
        when :closed
          @failure_count = 0
        end
      end
    end

    def on_failure
      @lock.synchronize do
        case @state
        when :closed
          @failure_count += 1
          open_circuit if @failure_count >= @failure_threshold
        when :half_open
          open_circuit
        end
      end
    end


    # -------------------------
    # Helpers
    # -------------------------

    def open_circuit
      @state = :open
      @opened_at = @clock.call
      @failure_count = 0
      @half_open_attempts = 0
    end

    def close_circuit
      @state = :closed
      @opened_at = nil
      @failure_count = 0
      @half_open_attempts = 0
    end

    def cooldown_elapsed?
      return false unless @opened_at
      (@clock.call - @opened_at) >= @cooldown
    end
    
    def wrap_with_retry(block)
      return block unless @retry_policy
      -> { @retry_policy.call { block.call } }
    end

    def wrap_with_timeout(block)
      return block unless @timeout_policy
      -> { @timeout_policy.call { block.call } }
    end

  end
end
