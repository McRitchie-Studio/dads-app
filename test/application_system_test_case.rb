require "test_helper"
require "capybara/selenium/driver_specializations/chrome_driver"

# Chrome 159 (the ubuntu-latest runner's Chrome since mid-December 2026) refuses
# the wildcard origin Capybara 3.40's ChromeDriver#reset! sends to
# Storage.clearDataForOrigin ("invalid argument: * is not a valid URL"), so every
# system test errored in teardown. Fall back to clearing cookies plus the app
# server's own origin, which is all this app ever writes to. Drop this shim when
# a Capybara release stops sending "*".
module ChromeWildcardStorageClear
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    server = Capybara.current_session.server
    super(cmd, params.merge(origin: server.base_url)) if server
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeWildcardStorageClear)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ]

  # The controls are icon buttons named by aria-label.
  Capybara.enable_aria_label = true
end
