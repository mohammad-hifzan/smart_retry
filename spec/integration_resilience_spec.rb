# frozen_string_literal: true

RSpec.describe 'SmartRetry integration' do
  let(:sleep_fn) { ->(_) {} }

  before do
    @time = Time.now
  end

  let(:clock) { -> { @time } }

  let(:retry_policy) do
    SmartRetry::RetryPolicy.new(
      max_attempts: 3,
      base_delay: 0.1,
      sleep_fn: sleep_fn
    )
  end

  let(:circuit_breaker) do
    SmartRetry::CircuitBreaker.new(
      failure_threshold: 2,
      cooldown: 10,
      half_open_requests: 1,
      clock: clock
    )
  end

  it 'retries within a single logical call' do
    attempts = 0

    expect do
      circuit_breaker.call do
        retry_policy.call do
          attempts += 1
          raise 'boom'
        end
      end
    end.to raise_error(RuntimeError)

    expect(attempts).to eq(3) # retries happened
    expect(circuit_breaker.failure_count).to eq(1) # ONE logical failure
  end

  it 'opens circuit after repeated failed calls' do
    2.times do
      retry_policy.call do
        circuit_breaker.call { raise 'boom' }
      end
    rescue StandardError
      nil
    end

    expect(circuit_breaker.state).to eq(:open)
  end

  it 'blocks calls while open' do
    2.times do
      retry_policy.call do
        circuit_breaker.call { raise 'boom' }
      end
    rescue StandardError
      nil
    end

    expect do
      retry_policy.call do
        circuit_breaker.call { 'nope' }
      end
    end.to raise_error(SmartRetry::CircuitOpenError)
  end

  it 'allows recovery after cooldown' do
    2.times do
      retry_policy.call do
        circuit_breaker.call { raise 'boom' }
      end
    rescue StandardError
      nil
    end

    @time += 11

    result = retry_policy.call do
      circuit_breaker.call { 'recovered' }
    end

    expect(result).to eq('recovered')
    expect(circuit_breaker.state).to eq(:closed)
  end

  it 'handles a sustained outage and recovers correctly' do
    # Use state to track service health rather than call count
    service_down = true

    service = lambda {
      raise 'service down' if service_down

      'ok'
    }

    # STEP 1: Trip circuit (2 logical failures)
    2.times do
      circuit_breaker.call do
        retry_policy.call(&service)
      end
    rescue RuntimeError, SmartRetry::CircuitOpenError
    end

    expect(circuit_breaker.state).to eq(:open)

    # STEP 2: Cooldown
    @time += 11

    # STEP 3: Half-open attempt (still fails → reopens)
    begin
      circuit_breaker.call do
        retry_policy.call(&service)
      end
    rescue RuntimeError
    end

    expect(circuit_breaker.state).to eq(:open)

    # STEP 4: Cooldown again + Service recovery
    @time += 11
    service_down = false

    # STEP 5: Service recovered
    result = circuit_breaker.call do
      retry_policy.call(&service)
    end

    expect(result).to eq('ok')
    expect(circuit_breaker.state).to eq(:closed)
  end
end
