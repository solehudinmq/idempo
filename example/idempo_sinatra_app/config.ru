# frozen_string_literal: true

$LOAD_PATH.unshift(__dir__)

require_relative "app"

# Adding Rack's built-in logging middleware to the application.
use Rack::CommonLogger

# Tells the Rack server which application should handle all HTTP requests.
run PaymentServiceApp
