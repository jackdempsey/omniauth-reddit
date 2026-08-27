# frozen_string_literal: true

require 'bundler/setup'
require 'minitest/autorun'
require 'rack/test'
require 'uri'
require 'webmock/minitest'
require 'omniauth-reddit'
require 'omniauth/strategies/reddit'
require 'mocha/minitest'

module RedditHostAssertions
  REDDIT_DOMAIN = 'reddit.com'

  # A substring or unanchored regexp match on "reddit.com" also accepts
  # lookalike hosts such as "reddit.com.badactor.com" and "notreddit.com".
  # Compare the parsed host instead, so only the domain itself and its
  # subdomains pass.
  def reddit_host?(url)
    host = URI.parse(url).host
    return false if host.nil?

    host == REDDIT_DOMAIN || host.end_with?(".#{REDDIT_DOMAIN}")
  end

  def assert_reddit_host(url)
    assert reddit_host?(url), "expected #{url} to point at #{REDDIT_DOMAIN}"
  end

  def refute_reddit_host(url)
    refute reddit_host?(url), "expected #{url} not to point at #{REDDIT_DOMAIN}"
  end
end

class StrategyTestCase < Minitest::Test
  include RedditHostAssertions

  def setup
    @client_id = 'rdt123'
    @client_secret = '53cr3tz'
  end

  def strategy
    @strategy ||= begin
      args = [@client_id, @client_secret, @options].compact
      OmniAuth::Strategies::Reddit.new(nil, *args).tap do |strategy|
        strategy.stubs(:request).returns(@request)
      end
    end
  end
end

class StrategyIntegrationTestCase < Minitest::Test
  include Rack::Test::Methods

  def app
    Rack::Builder.new do
      use OmniAuth::Builder do
        provider :reddit, 'id', 'secret'
      end
      run ->(env) { [404, { 'Content-Type' => 'text/plain' }, [env.key?('omniauth.auth').to_s]] }
    end.to_app
  end
end
