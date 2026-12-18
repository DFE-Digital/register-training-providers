# NOTE: Used for mainly for screenshot
Capybara.asset_host = "http://localhost:#{ENV.fetch("PORT", 1025)}"
Capybara.save_path = "tmp/screenshots/"

# --no-sandbox is required in CI, where Chrome runs as root in the workflow
# container without the user namespace it needs to sandbox itself.
require "capybara/selenium/driver"

# Chrome 127+ rejects "*" as an origin for Storage.clearDataForOrigin, which
# Capybara 3.40 still sends from ChromeDriver#reset!. The browser has already
# been sent to about:blank by then, so ignoring that one rejected command keeps
# the reset working instead of failing the example and poisoning the session
# for everything that follows. The specialization is applied lazily on first
# browser use, so this patches the module rather than the driver instance.
module Capybara::Selenium::Driver::ChromeDriver
  alias_method :execute_cdp_without_origin_workaround, :execute_cdp

  def execute_cdp(cmd, params = {})
    execute_cdp_without_origin_workaround(cmd, params)
  rescue ::Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin"
  end
end

Capybara.register_driver :headless_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument("--headless=new")
  options.add_argument("--no-sandbox")
  options.add_argument("--disable-dev-shm-usage")
  options.add_argument("--window-size=1400,1600")
  options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?

  # Chrome 158 errors with "Node with given id does not belong to the document"
  # when Capybara checks visibility with its injected isDisplayed atom, because
  # the atom caches node ids. Native displayed uses the driver endpoint instead.
  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options, native_displayed: true)
end

Capybara.javascript_driver = :headless_chrome

Capybara::Screenshot.prune_strategy = :keep_last_run

timestamp = Time.zone.now.strftime("%Y-%m-%d-%H-%M-%S")

Capybara::Screenshot.register_filename_prefix_formatter(:rspec) do |example|
  description = example.full_description
                       .downcase
                       .gsub(/\s+/, "-") # spaces → dashes
                       .gsub(/["<>|:*?\\\/\r\n]/, "") # remove invalid characters
                       .gsub(/[^a-z0-9\-_]/, "") # strip anything not a-z, 0-9, -, _

  "#{description}_#{timestamp}"
end

Capybara::Screenshot::RSpec::REPORTERS["RSpec::Core::Formatters::HtmlFormatter"] = Capybara::Screenshot::RSpec::HtmlEmbedReporter
