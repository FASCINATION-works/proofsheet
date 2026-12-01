# frozen_string_literal: true

module Proofsheet
  class ShotConfig
    FORMATS = %w[png webp].freeze
    OPTIONAL = %w[wait_for click clicked_wait_for hover hovered_wait_for scroll_to scroll_by frame
                  frame_scroll_to frame_scroll_by path_script resolved_wait_for quality].freeze
    OUTPUT_SETTINGS = %w[viewport scale format output_dir].freeze

    ClipSpec = Data.define(:selector, :full_width, :padding, :max_height)
    Expectation = Data.define(:selector, :text)

    Shot = Data.define(:name, :path_template, :wait_for, :click, :clicked_wait_for, :hover, :hovered_wait_for,
                       :scroll_to, :scroll_by, :frame, :frame_scroll_to, :frame_scroll_by, :clip, :expectation,
                       :path_script, :resolved_wait_for, :viewport, :scale, :format, :quality, :output_dir) do
      def clip?
        !clip.nil?
      end

      def filename
        "#{name}.#{format}"
      end
    end

    def self.expectation(raw)
      return if raw.nil?

      Expectation.new(selector: raw.fetch("selector"), text: raw.fetch("text"))
    end

    # defaults holds the manifest-wide viewport, scale, format and output_dir that a shot can override.
    def initialize(data, defaults:, path:)
      @data = data
      @defaults = defaults
      @path = path
    end

    def names
      @data.keys
    end

    def fetch(name)
      raw = @data[name]
      raise Error, "unknown shot #{name.inspect} — known shots: #{names.join(", ")}" if raw.nil?

      Shot.new(name: name, path_template: raw.fetch("path"), **optional(raw),
               clip: clip_spec(raw["clip"]), expectation: self.class.expectation(raw["expect"]),
               **output_settings(name, raw))
    rescue KeyError => e
      raise Error, "#{name}: #{e.message} in #{@path}"
    end

    private

    def optional(raw)
      OPTIONAL.to_h { |key| [key.to_sym, raw[key]] }
    end

    def output_settings(name, raw)
      settings = OUTPUT_SETTINGS.to_h { |key| [key.to_sym, raw.fetch(key, @defaults.fetch(key.to_sym))] }
      return settings if FORMATS.include?(settings[:format])

      raise Error, "#{name}: unknown format #{settings[:format].inspect} — use one of #{FORMATS.join(", ")}"
    end

    def clip_spec(raw)
      return if raw.nil?

      ClipSpec.new(selector: raw.fetch("selector"), full_width: raw.fetch("full_width", false),
                   padding: raw.fetch("padding", 0), max_height: raw["max_height"])
    end
  end
end
