# frozen_string_literal: true

module Proofsheet
  # Takes a shot's screenshot from an open browser, then crops and encodes it.
  class ShotImage
    def initialize(browser, out: $stdout)
      @browser = browser
      @out = out
    end

    def call(shot)
      rect = measure(shot) if shot.clip?
      png = hovered(shot) { @browser.screenshot_png }
      return png unless shot.clip? || shot.format != "png" || shot.quality

      require "vips"
      image = Vips::Image.new_from_buffer(png, "")
      verify_scale(shot, image)
      image = crop(image, clip_for(shot, rect, image)) if shot.clip?
      encode(shot, image)
    end

    private

    def measure(shot)
      clip = shot.clip
      rect = @browser.rect_for(clip.selector, margin: clip.padding, max_height: clip.max_height)
      return rect unless clip.max_height

      rect.merge("height" => [rect["height"], clip.max_height].min)
    end

    # Hovers after any clip is measured, so scrolling the element into view cannot dismiss the hover.
    def hovered(shot)
      @browser.hover(shot.hover, wait_for: shot.hovered_wait_for) if shot.hover
      yield
    end

    def encode(shot, image)
      options = shot.quality ? "[Q=#{shot.quality}]" : ""
      image.write_to_buffer(".#{shot.format}#{options}")
    end

    def crop(image, clip)
      @out.puts "  cropped to #{clip}"
      image.crop(clip.left, clip.top, clip.width, clip.height)
    end

    def clip_for(shot, rect, image)
      verify_fits(shot, rect)
      scaled = rect.transform_values { |value| value * shot.scale }
      Clip.from_rect(scaled, image_width: image.width, image_height: image.height,
                             full_width: shot.clip.full_width, padding: (shot.clip.padding * shot.scale).round)
    end

    def verify_fits(shot, rect)
      return if rect["height"] <= shot.viewport.last

      raise Error, "#{shot.name}: #{shot.clip.selector} is #{rect["height"].ceil}px tall, " \
                   "taller than the #{shot.viewport.last}px viewport"
    end

    def verify_scale(shot, image)
      width = shot.viewport.first * shot.scale
      return if image.width == width

      raise Error, "captured #{image.width}px wide but expected #{width}px — " \
                   "the browser is not at a device scale factor of #{shot.scale}"
    end
  end
end
