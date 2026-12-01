# frozen_string_literal: true

require "timeout"

module Proofsheet
  class Browser
    DRIVER = :proofsheet
    LOAD_TIMEOUT = 20
    SETTLE_TIME = 0.5

    LOADED = <<~JS
      document.readyState === "complete" &&
        (!document.fonts || document.fonts.status === "loaded") &&
        Array.from(document.querySelectorAll("iframe")).every(function (frame) {
          try {
            return !frame.contentDocument || frame.contentDocument.readyState === "complete";
          } catch (e) {
            return true;
          }
        })
    JS

    IMAGES_LOADED = "Array.from(document.images).every(function (image) { return image.complete; })"

    SCROLL_INTO_VIEW = <<~JS
      arguments[0].style.scrollMargin = arguments[1] + "px";
      arguments[0].scrollIntoView({block: "nearest"});
    JS

    SCROLL_TOP_INTO_VIEW = <<~JS
      var rect = arguments[0].getBoundingClientRect();
      var margin = arguments[1];
      var bottom = rect.top + Math.min(rect.height, arguments[2]) + margin;
      if (rect.top - margin < 0) window.scrollBy(0, rect.top - margin);
      else if (bottom > window.innerHeight) window.scrollBy(0, bottom - window.innerHeight);
    JS

    def initialize(host:, viewport:, scale: 1)
      @host = host
      @width, @height = viewport
      @scale = scale
    end

    def start
      require "capybara"
      require "selenium-webdriver"

      Capybara.register_driver(DRIVER) { |app| chrome(app) }
      Capybara.run_server = false
      Capybara.app_host = @host
      Capybara.default_max_wait_time = 10

      @session = Capybara::Session.new(DRIVER)
      @session.visit("/")
      fit_viewport
      self
    end

    def quit = @session&.quit

    def current_path = @session.current_path

    def visit(path, wait_for: nil)
      @session.visit(path)
      @session.assert_selector(wait_for, visible: :all) if wait_for
      Timeout.timeout(LOAD_TIMEOUT) { sleep 0.1 until @session.evaluate_script(LOADED) }
      sleep SETTLE_TIME
    end

    def sign_in(login, username, password)
      @session.visit(login.path)
      @session.fill_in(login.username_field, with: username)
      @session.fill_in(login.password_field, with: password)
      @session.click_button(login.submit)
    end

    def dismiss(selector, button)
      Timeout.timeout(LOAD_TIMEOUT) { sleep 0.1 until @session.evaluate_script(LOADED) }
      return unless @session.has_css?(selector, wait: 0)

      @session.within(selector) { @session.click_button(button) }
      @session.assert_no_selector(selector)
    end

    def shows?(selector, text)
      @session.has_css?(selector, text: text)
    end

    def click(selector, wait_for: nil)
      @session.find(selector).click
      @session.assert_selector(wait_for, visible: :all) if wait_for
      sleep SETTLE_TIME
    end

    def hover(selector, wait_for: nil)
      @session.find(selector).hover
      @session.assert_selector(wait_for, visible: :all) if wait_for
      Timeout.timeout(LOAD_TIMEOUT) { sleep 0.1 until @session.evaluate_script(IMAGES_LOADED) }
      sleep SETTLE_TIME
    end

    # Scrolls an element to the top, then by a number of pixels (negative scrolls up).
    def scroll(to: nil, by: nil)
      @session.find(to).execute_script("this.scrollIntoView({block: 'start', behavior: 'instant'})") if to
      @session.execute_script("window.scrollBy({top: arguments[0], behavior: 'instant'})", by) if by
      sleep SETTLE_TIME
    end

    def scroll_frame(frame, to: nil, by: nil)
      @session.within_frame(@session.find(frame)) { scroll(to: to, by: by) }
    end

    def evaluate(script) = @session.evaluate_script(script)

    def screenshot_png
      @session.driver.browser.screenshot_as(:png)
    end

    def image_url_for(selector)
      node = @session.find(selector, match: :first)
      tag_name = node.tag_name.downcase
      raise Error, "#{selector.inspect} selected <#{tag_name}>, expected <img>" unless tag_name == "img"

      url = @session.evaluate_script("arguments[0].currentSrc || arguments[0].src", node)
      raise Error, "#{selector.inspect} selected an image without a source" if url.nil? || url.empty?

      url
    end

    def rect_for(selector, margin: 0, max_height: nil)
      node = @session.find(selector, match: :first)
      if max_height
        @session.execute_script(SCROLL_TOP_INTO_VIEW, node, margin, max_height)
      else
        @session.execute_script(SCROLL_INTO_VIEW, node, margin)
      end
      sleep SETTLE_TIME
      @session.evaluate_script("arguments[0].getBoundingClientRect().toJSON()", node)
    end

    private

    def chrome(app)
      options = Selenium::WebDriver::Chrome::Options.new
      ["--headless=new", "--hide-scrollbars", "--force-device-scale-factor=#{@scale}",
       "--window-size=#{@width},#{@height}", "--disable-dev-shm-usage", "--no-sandbox",
       "--disable-gpu"].each { |argument| options.add_argument(argument) }
      Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
    end

    def fit_viewport
      @session.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride",
                                          width: @width, height: @height, deviceScaleFactor: @scale, mobile: false)
    end
  end
end
