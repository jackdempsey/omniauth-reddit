require_relative '../../test_helper'

class TestOmniAuthReddit < StrategyTestCase
  # Hosts that a substring or unanchored regexp match on "reddit.com" accepts,
  # but that Reddit does not control.
  LOOKALIKE_HOSTS = [
    'https://reddit.com.badactor.com',
    'https://reddit.com.badactor.com/api/v1/authorize',
    'https://www.reddit.com.badactor.com',
    'https://redditxcom.badactor.com',
    'https://notreddit.com',
    'https://reddit.company.example'
  ].freeze

  def test_it_has_the_correct_site
    assert_equal 'https://ads-api.reddit.com', strategy.client.site
    assert_reddit_host strategy.client.site
  end

  def test_it_has_the_correct_authorize_url
    assert_equal 'https://www.reddit.com/api/v1/authorize', strategy.client.authorize_url
    assert_reddit_host strategy.client.authorize_url
  end

  def test_it_has_the_correct_token_url
    assert_equal 'https://www.reddit.com/api/v1/access_token', strategy.client.token_url
    assert_reddit_host strategy.client.token_url
  end

  def test_it_rejects_lookalike_hosts
    LOOKALIKE_HOSTS.each { |url| refute_reddit_host url }
  end

  def test_an_overridden_site_does_not_pass_the_host_check
    @options = { client_options: { site: 'https://reddit.com.badactor.com' } }
    refute_reddit_host strategy.client.site
  end

  # Reddit OAuth requests require an HTTP Basic Authorization header
  # The format is:
  # Authorization: Basic base64encode(client_id:client_secret)
  def test_it_should_build_a_basic_authorization_header
    assert_equal 'Basic cmR0MTIzOjUzY3IzdHo=', strategy.basic_auth_header
  end
end

class OmniAuthRedditIntegrationTests < StrategyIntegrationTestCase
  def test_callback_request_should_include_authorization_header
    # WebMock converts the Authorization header into a username:password URL
    # https://github.com/bblimke/webmock/blob/2c596fa8ce9217a05ce2c188df8593431dc96796/lib/webmock/http_lib_adapters/net_http.rb#L240
    stub_request(:post, 'https://www.reddit.com/api/v1/access_token')
      .with(
        body: { 'code' => 'requestcode', 'grant_type' => 'authorization_code',
                'redirect_uri' => 'http://example.org/auth/reddit/callback' },
        headers: {
          'Accept' => '*/*',
          'Accept-Encoding' => 'gzip;q=1.0,deflate;q=0.6,identity;q=0.3',
          'Authorization' => 'Basic aWQ6c2VjcmV0',
          'Content-Type' => 'application/x-www-form-urlencoded'
        }
      )
      .to_return(status: 200, body: '', headers: {})

    get '/auth/reddit/callback?state=state&code=requestcode', {},
        'rack.session' => { 'callback_confirmed' => true, 'omniauth.state' => 'state' }
    assert_requested :post, 'https://www.reddit.com/api/v1/access_token'
  end
end
