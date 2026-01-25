# frozen_string_literal: true
require "spec_helper"

RSpec.describe SmartRetry::CircuitBreaker do
  let(:time) { Time.now }
  # let(:clock) { -> { time } }

  subject do
    described_class.new(
      failure_threshold: 2,
      cooldown: 10,
      half_open_requests: 1,
      clock: clock
    )
  end

  before do
    @current_time = Time.now
  end

  let(:clock) do
    -> { @current_time }
  end

  it "allows calls when closed" do
    expect { subject.call { "ok" } }.not_to raise_error
  end

  it "opens after failure threshold" do
    2.times do
      expect {
        subject.call { raise "boom" }
      }.to raise_error(RuntimeError)
    end

    expect {
      subject.call { "fail fast" }
    }.to raise_error(SmartRetry::CircuitOpenError)
  end

  it "moves to half-open after cooldown" do
    2.times { subject.call { raise "boom" } rescue nil }
    @current_time += 11

    expect {
      subject.call { "recovery" }
    }.not_to raise_error
  end

  it "closes after successful half-open call" do
    2.times { subject.call { raise "boom" } rescue nil }

    @current_time += 11
    subject.call { "ok" }

    expect(subject.state).to eq(:closed)
  end

  it "reopens if half-open fails" do
    2.times { subject.call { raise "boom" } rescue nil }

    @current_time += 11

    expect {
      subject.call { raise "fail again" }
    }.to raise_error(RuntimeError)

    expect(subject.state).to eq(:open)
  end

  context "with retry policy" do
    let(:retry_policy) do
      SmartRetry::RetryPolicy.new(
        max_attempts: 3,
        base_delay: 1,
        jitter: :none,
        sleep_fn: ->(_) {} # no real sleeping in specs
      )
    end

    subject do
      described_class.new(
        failure_threshold: 2,
        cooldown: 10,
        half_open_requests: 1,
        clock: clock,
        retry_policy: retry_policy
      )
    end

    it "retries failed execution before surfacing error" do
      attempts = 0

      expect {
        subject.call do
          attempts += 1
          raise "boom"
        end
      }.to raise_error(RuntimeError)

      expect(attempts).to eq(3)
    end

    it "counts retried failures as a single circuit failure" do
      subject.call { raise "boom" } rescue nil

      expect(subject.failure_count).to eq(1)
      expect(subject.state).to eq(:closed)
    end

    it "opens circuit based on failed calls, not retry attempts" do
      2.times { subject.call { raise "boom" } rescue nil }

      expect(subject.state).to eq(:open)
    end

    it "does not retry when circuit is open" do
      2.times { subject.call { raise "boom" } rescue nil }

      attempts = 0

      expect {
        subject.call do
          attempts += 1
          "should never execute"
        end
      }.to raise_error(SmartRetry::CircuitOpenError)

      expect(attempts).to eq(0)
    end

    it "applies retry policy in half-open state" do
      2.times { subject.call { raise "boom" } rescue nil }

      @current_time += 11

      attempts = 0

      expect {
        subject.call do
          attempts += 1
          raise "fail again"
        end
      }.to raise_error(RuntimeError)

      expect(attempts).to eq(3)
      expect(subject.state).to eq(:open)
    end
  end
end
