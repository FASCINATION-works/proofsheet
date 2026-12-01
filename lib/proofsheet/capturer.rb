# frozen_string_literal: true

require "fileutils"
require "pathname"

module Proofsheet
  class Capturer
    def initialize(manifest:, host:, root: Dir.pwd, credentials: nil, out: $stdout, **collaborators)
      @manifest = manifest
      @host = host
      @root = Pathname(root)
      @credentials = credentials
      @out = out
      @browser_class = collaborators.fetch(:browser_class, Browser)
      @fetcher = collaborators.fetch(:fetcher, Download)
    end

    def capture(names = @manifest.names + @manifest.image_names)
      shots, images = split(names)
      username, password = authentication

      images.select(&:url).each { |image| download(image) }
      browse(shots, images.select(&:page), username, password)
    ensure
      @browser&.quit
    end

    private

    def split(names)
      images, shots = names.partition { |name| @manifest.image_names.include?(name) }
      [shots.map { |name| @manifest.shot(name) }, images.map { |name| @manifest.image(name) }]
    end

    # One browser per viewport and scale. Page images use the default session, since the
    # viewport and scale decide which source a responsive <img> selects.
    def browse(shots, pages, username, password)
      default = [@manifest.viewport, @manifest.scale]
      sessions(shots, pages, default).each do |(viewport, scale), group|
        open_browser(viewport, scale, username, password)
        group.each { |shot| capture_shot(shot) }
        pages.each { |image| download_page_image(image) } if [viewport, scale] == default
      end
    end

    def sessions(shots, pages, default)
      shots.group_by { |shot| [shot.viewport, shot.scale] }.tap do |groups|
        groups[default] ||= [] if pages.any?
      end
    end

    def open_browser(viewport, scale, username, password)
      @browser&.quit
      @browser = @browser_class.new(host: @host, viewport: viewport, scale: scale).start
      sign_in(username, password) if @manifest.login
      dismiss = @manifest.dismiss
      @browser.dismiss(dismiss.selector, dismiss.button) if dismiss
    end

    def download(image, url = image.url)
      @out.puts image.name
      write(image, downloaded_png(image, url))
    end

    def download_page_image(image)
      @browser.visit(image.page)
      download(image, @browser.image_url_for(image.selector))
    end

    def downloaded_png(image, url)
      require "vips"
      Vips::Image.new_from_buffer(@fetcher.call(url), "").write_to_buffer(".png")
    rescue Vips::Error => e
      raise Error, "#{image.name}: downloaded data is not a supported image: #{e.message}"
    end

    def authentication
      return [nil, nil] unless @manifest.login

      username = @credentials.username
      expected = @manifest.expected_username
      if expected && username != expected
        raise Error, "credentials hold #{username.inspect} but the manifest expects #{expected.inspect}"
      end

      [username, @credentials.password]
    end

    def sign_in(username, password)
      login = @manifest.login
      @browser.sign_in(login, username, password)
      verify(login.expectation, "sign in") if login.expectation
    end

    def capture_shot(shot)
      @out.puts shot.name
      @browser.visit(@manifest.path_for(shot), wait_for: shot.wait_for)
      verify(shot.expectation, shot.name) if shot.expectation
      resolve_path(shot) if shot.path_script
      interact(shot)
      write(shot, ShotImage.new(@browser, out: @out).call(shot), shot.output_dir)
    end

    def interact(shot)
      @browser.click(shot.click, wait_for: shot.clicked_wait_for) if shot.click
      shot.steps.each { |step| run(step) }
      @browser.scroll(to: shot.scroll_to, by: shot.scroll_by) if shot.scroll_to || shot.scroll_by
      return unless shot.frame_scroll_to || shot.frame_scroll_by

      @browser.scroll_frame(shot.frame, to: shot.frame_scroll_to, by: shot.frame_scroll_by)
    end

    def run(step)
      case step.action
      when "click" then @browser.click(step.value)
      when "focus" then @browser.focus(step.value)
      when "press" then @browser.press(step.value)
      when "type" then @browser.type(step.value, into: step.into)
      when "wait_for" then @browser.wait_for(step.value)
      end
    end

    def resolve_path(shot)
      path = @browser.evaluate(shot.path_script)
      raise Error, "#{shot.name}: path_script did not return a path" if path.nil? || path.empty?

      @browser.visit(path, wait_for: shot.resolved_wait_for)
    end

    def verify(expectation, context)
      return if @browser.shows?(expectation.selector, expectation.text)

      raise Error, "#{context}: #{@browser.current_path} does not show #{expectation.text.inspect}"
    end

    def write(item, data, dir = @manifest.output_dir)
      path = @root.join(dir, item.filename)
      FileUtils.mkdir_p(path.dirname)
      path.binwrite(data)
      @out.puts "  wrote #{path.relative_path_from(@root)}"
    end
  end
end
