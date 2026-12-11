# frozen_string_literal: true

source "https://rubygems.org"

ruby file: ".ruby-version"

gem "rails", "~> 8.1.3"

gem "bootstrap", "~> 5.3.8"
gem "dartsass-sprockets", "~> 3.2"
gem "jbuilder"
gem "nokogiri", "~> 1.19"
gem "rails-i18n", "~> 8.1"
gem "sprockets-rails", require: "sprockets/railtie"
gem "terser"

# Authentication
gem "devise", "~> 5.0"
gem "devise-i18n"
gem "devise_invitable"
gem "omniauth", "~> 2.4"
gem "omniauth_openid_connect", "~> 0.8"
gem "omniauth-rails_csrf_protection"
gem "simple_token_authentication", github: "gonzalo-bulnes/simple_token_authentication"

gem "datagrid", "~> 1.x"
gem "dry-struct"
gem "faraday"
gem "kaminari" # TODO: Remove when removing datagrid
gem "pagy", "~> 43.8"
gem "pg"
gem "puma"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Use ActiveStorage variant
gem "image_processing", "~> 2.3"
gem "ruby-vips", "~> 2.0"

group :development do
  gem "listen", "~> 3.10"
  gem "web-console", ">= 4.1.0"
end

group :development, :test do
  gem "active_record_doctor"
  gem "bundler-audit", require: false
  gem "byebug"
  gem "lookbook"
  gem "rack-mini-profiler", require: false
  gem "rubocop", require: false
  gem "rubocop-capybara", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rake", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
end

group :test do
  gem "capybara", ">= 2.15"
  gem "cuprite"
  gem "formulaic"
  gem "minitest", "~> 6"
  gem "rails-controller-testing"
  gem "rspec-activemodel-mocks"
  gem "rspec-html-matchers"
  gem "rspec-rails"
  gem "shoulda-matchers"
  gem "simplecov", require: false
  gem "simplecov-console", require: false
  # gem "minitest-rails-capybara"
  # gem "sinatra", require: false
  # gem "vcr"
  # gem "webmock"
end

group :production do
  gem "dalli", "~> 5.4"
  gem "passenger", "~> 6.0"
end

gem "active_storage_validations", "~> 4.1"
gem "acts_as_list", "~> 1.2"
gem "friendly_id", "~> 5.7"
gem "record_tag_helper", "~> 1.0" # Add helpers removed from Rails core in Rails 5

# Manage file uploads
gem "shrine", "~> 3.11"

# Add email notifications on errors
gem "exception_notification"
gem "letter_opener", group: :development

# Geocode Sites positions
gem "geocoder", "~> 1.8"

gem "action_policy", "~> 0.7"
gem "addressable", "~> 2.10"
gem "anyway_config", "~> 2.9"
gem "benchmark", "~> 0.5.0"
gem "brakeman", group: %i[test development], require: false
gem "csv", "~> 3.3"
gem "debug", group: %i[test development], platforms: %i[mri windows], require: "debug/prelude"
gem "dekorator", "~> 1.4"
gem "diffy", "~> 3.4"
gem "erb_lint", require: false
gem "ferrum_pdf", "~> 3.2"
gem "hotwire-spark", group: :development
gem "importmap-rails", "~> 2.0"
gem "jquery-rails", "~> 4.6"
gem "jquery-ui-rails", "~> 8.0"
gem "requestjs-rails", "~> 0.0.12"
gem "rubanok", "~> 0.5"
gem "ruby-lsp", "~> 0.26.11", require: false, group: :development
gem "scenic", "~> 1.8"
gem "stimulus-rails", "~> 1.2"
gem "store_attribute", "~> 2.3"
gem "turbo-rails", "~> 2.0"
gem "view_component", "~> 4"

gem "json", "~> 3.2"
