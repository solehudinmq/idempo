# frozen_string_literal: true

module Idempo
  # Railtie for integrating Idempo middleware into a Rails application.
  class Railtie < ::Rails::Railtie
    # Configure the middleware to be used in the Rails application.
    # @param app [Rails::Application] The Rails application instance.
    initializer "idempo.configure_rails_initialization" do |app|
      # Add the Idempo middleware to the Rails application's middleware stack.
      app.middleware.use Idempo::Middleware
    end
  end
end
