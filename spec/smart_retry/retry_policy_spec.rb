# frozen_string_literal: true

require 'spec_helper'
require 'smart_retry/retry_policy'

RSpec.describe SmartRetry::RetryPolicy do
  let(:elapsed_time) { 0.0 }

  let(:sleep_fn) do
    time = elapsed_time
    ->(seconds) { time += seconds }.tap do |fn|
      fn.define_singleton_method(:elapsed) { time }
    end
  end

  def elapsed(fnc)
    fnc.elapsed
  end

  it 'returns result when block succeeds on first attempt' do
    policy = described_class.new(
      max_attempts: 3,
      sleep_fn: sleep_fn
    )

    result = policy.call { 'ok' }

    expect(result).to eq('ok')
    expect(elapsed(sleep_fn)).to eq(0.0)
  end

  it 'retries on retryable error and eventually succeeds' do
    attempts = 0

    policy = described_class.new(
      max_attempts: 3,
      base_delay: 0.5,
      sleep_fn: sleep_fn
    )

    result = policy.call do
      attempts += 1
      raise StandardError if attempts < 3

      'success'
    end

    expect(result).to eq('success')
    expect(attempts).to eq(3)

    # delays: 0.5 + 1.0
    expect(elapsed(sleep_fn)).to eq(1.5)
  end

  it 'raises error after max attempts are exhausted' do
    policy = described_class.new(
      max_attempts: 2,
      base_delay: 0.5,
      sleep_fn: sleep_fn
    )

    expect do
      policy.call { raise 'boom' }
    end.to raise_error(RuntimeError)

    # one delay before final failure
    expect(elapsed(sleep_fn)).to eq(0.5)
  end

  it 'does not retry errors not listed in retry_on' do
    attempts = 0

    policy = described_class.new(
      max_attempts: 3,
      retry_on: [IOError],
      sleep_fn: sleep_fn
    )

    expect do
      policy.call do
        attempts += 1
        raise ArgumentError
      end
    end.to raise_error(ArgumentError)

    expect(attempts).to eq(1)
    expect(elapsed(sleep_fn)).to eq(0.0)
  end

  it 'caps delay at max_delay' do
    attempts = 0

    policy = described_class.new(
      max_attempts: 4,
      base_delay: 1,
      max_delay: 2,
      sleep_fn: sleep_fn
    )

    expect do
      policy.call do
        attempts += 1
        raise StandardError
      end
    end.to raise_error(StandardError)

    # delays: 1, 2, 2
    expect(elapsed(sleep_fn)).to eq(5)
  end

  it 'does not apply jitter by default' do
    policy = described_class.new(
      max_attempts: 3,
      base_delay: 1,
      sleep_fn: sleep_fn
    )

    expect do
      policy.call { raise StandardError }
    end.to raise_error(StandardError)

    # delays: 1 + 2
    expect(elapsed(sleep_fn)).to eq(3)
  end

  it 'applies full jitter within expected bounds' do
    policy = described_class.new(
      max_attempts: 3,
      base_delay: 1,
      jitter: :full,
      retry_on: [StandardError],
      sleep_fn: sleep_fn
    )

    expect do
      policy.call { raise StandardError }
    end.to raise_error(StandardError)

    total = elapsed(sleep_fn)

    # attempt 1: rand(0..1)
    # attempt 2: rand(0..2)
    expect(total).to be >= 0.0
    expect(total).to be <= 3.0
  end
end
