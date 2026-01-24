# frozen_string_literal: true

module SmartRetry
  class Config
    attr_accessor :clock

    def initialize
      @clock = -> { Time.now }
      @services = {}
    end

    def default(&block)
      service(:default, &block)
    end

    def service(name, &block)
      @services[name.to_sym] ||= ServiceConfig.new
      block.call(@services[name.to_sym])
    end

    def fetch(name)
      @services[name.to_sym] || @services[:default]
    end
  end
end
