# SmartRetry

SmartRetry provides **robust retry and circuit breaker patterns** for Ruby and Rails applications. It helps your services recover from transient failures, avoid cascading outages, and gracefully handle sustained outages.

---

## Installation

```ruby
gem "smart_retry"

base_delay = 2s, backoff = exponential

:full jitter → delay randomly chosen from 0..current_delay
:equal jitter → delay randomly in the second half of the current_delay


circuit_breaker.call do
  retry_policy.call do
    service.call
  end
end


timeout_policy = SmartRetry::TimeoutPolicy.new(timeout: 5) # seconds

circuit_breaker = SmartRetry::CircuitBreaker.new(
  failure_threshold: 3,
  cooldown: 10,
  half_open_requests: 1,
  retry_policy: retry_policy,
  timeout_policy: timeout_policy
)

retry_policy = SmartRetry::RetryPolicy.new(max_attempts: 3, sleep_fn: ->(_) {})
circuit_breaker = SmartRetry::CircuitBreaker.new(clock: -> { simulated_time })

require "smart_retry"

retry_policy = SmartRetry::RetryPolicy.new(
  max_attempts: 3,
  base_delay: 0.5,
  jitter: :full
)

circuit_breaker = SmartRetry::CircuitBreaker.new(
  failure_threshold: 2,
  cooldown: 10,
  half_open_requests: 1,
  retry_policy: retry_policy
)

service = -> {
  # simulate service call
  raise "down" if rand < 0.5
  "ok"
}

result = circuit_breaker.call do
  retry_policy.call { service.call }
end

puts result # => "ok"

retry_policy = SmartRetry::RetryPolicy.new(max_attempts: 3, sleep_fn: ->(_) {})
circuit_breaker = SmartRetry::CircuitBreaker.new(clock: -> { simulated_time })

┌───────────────────────────┐
│       CircuitBreaker      │   ← protects the system
│   ┌───────────────────┐  │
│   │    RetryPolicy     │  │   ← retries transient failures
│   │   ┌───────────┐   │  │
│   │   │  Service  │   │  │
│   │   └───────────┘   │  │
│   └───────────────────┘  │
└───────────────────────────┘

---

## 8. Simulating a Production Outage

You can test SmartRetry behavior under a **sustained outage** scenario, including retries, circuit breaker transitions, and recovery.