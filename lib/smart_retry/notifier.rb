# frozen_string_literal: true

module SmartRetry
  module Notifier
    @subscribers = []

    def self.subscribe(&block)
      @subscribers << block
    end

    def self.publish(event)
      @subscribers.each { |s| s.call(event) }
    end
  end
end
