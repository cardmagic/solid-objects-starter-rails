ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "solid_objects/test_helper"

module ActiveSupport
  class TestCase
    # Actor turns commit on their own connections, so tests do not wrap each
    # case in a transaction, and concurrent callers need separate connections.
    self.use_transactional_tests = false

    include SolidObjects::TestHelper

    setup { reset_actors! }
    teardown { reset_actors! }
  end
end
