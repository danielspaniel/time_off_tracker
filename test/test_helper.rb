require "simplecov"
SimpleCov.start "rails" do
  add_filter "/test/"
  add_filter "/config/"
  add_filter "/vendor/"

  add_group "Controllers", "app/controllers"
  add_group "Models", "app/models"
  add_group "Mailers", "app/mailers"
  add_group "Services", "app/services"
  add_group "Policies", "app/policies"
  add_group "Serializers", "app/serializers"
  add_group "Helpers", "app/helpers"
end

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    parallelize_setup do |worker|
      SimpleCov.command_name "#{SimpleCov.command_name}-#{worker}"
    end

    parallelize_teardown do |worker|
      SimpleCov.result
    end

    include FactoryBot::Syntax::Methods
  end
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
end

require "capybara/cuprite"
Capybara.register_driver(:cuprite) do |app|
  Capybara::Cuprite::Driver.new(app, window_size: [ 1400, 900 ], headless: true,
                                     timeout: 60, process_timeout: 60)
end
