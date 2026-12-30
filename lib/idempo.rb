# frozen_string_literal: true

require_relative "idempo/version"
require_relative "idempo/store/base"
require_relative "idempo/store/memory"
require_relative "idempo/store/redis"
require_relative "idempo/configuration"
require_relative "idempo/middleware"
require_relative "idempo/railtie" if defined?(Rails::Railtie)

module Idempo
  class << self
    # Get the current configuration for Idempo.
    #
    # @return [Idempo::Configuration] The current configuration instance.
    def configuration
      @configuration ||= Configuration.new
    end

    # Configure Idempo with a block, allowing users to set various configuration options.
    #
    # @yieldparam config [Idempo::Configuration] The configuration instance to modify.
    def configure
      yield(configuration)
    end

    # Reset the configuration to a new instance of Idempo::Configuration.
    #
    # This method can be used to clear any existing configuration and start fresh.
    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
