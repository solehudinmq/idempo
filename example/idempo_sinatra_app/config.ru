# frozen_string_literal: true

$LOAD_PATH.unshift(__dir__)

require_relative "app"

# Opsional: logging Rack di development/staging
use Rack::CommonLogger

run PaymentServiceApp
