# frozen_string_literal: true

require "yaml"

module Proofsheet
  class Manifest
    Login = Data.define(:path, :username_field, :password_field, :submit, :expectation)
    Dismissal = Data.define(:selector, :button)

    DEFAULT_PATH = "proofsheet.yml"

    def self.load(path = DEFAULT_PATH)
      new(YAML.safe_load_file(path), path: path)
    rescue Errno::ENOENT
      raise Error, "manifest not found: #{path}"
    rescue Psych::Exception => e
      raise Error, "could not read #{path}: #{e.message}"
    end

    attr_reader :path

    def initialize(data, path: DEFAULT_PATH)
      @data = data
      @path = path
    end

    def host
      @data["host"]
    end

    def expected_username
      @data.dig("expect", "username")
    end

    def viewport
      defaults.fetch("viewport", [1440, 900])
    end

    def output_dir
      defaults.fetch("output_dir", "screenshots")
    end

    def scale
      defaults.fetch("scale", 1)
    end

    def format
      defaults.fetch("format", "png")
    end

    def credentials
      @data.fetch("credentials")
    end

    def login
      raw = @data["login"]
      return if raw.nil?

      Login.new(path: raw.fetch("path"), username_field: raw.fetch("username_field"),
                password_field: raw.fetch("password_field"), submit: raw.fetch("submit"),
                expectation: ShotConfig.expectation(raw["expect"]))
    end

    def dismiss
      raw = @data["dismiss"]
      return if raw.nil?

      Dismissal.new(selector: raw.fetch("selector"), button: raw.fetch("button"))
    rescue KeyError => e
      raise Error, "dismiss: #{e.message} in #{@path}"
    end

    def names
      shot_data.keys
    end

    def shots
      names.map { |name| shot(name) }
    end

    def image_names = image_config.names

    def image(name) = image_config.fetch(name)

    def layer_path(layer)
      if layer.shot
        source = shot(layer.shot)
        return File.join(source.output_dir, source.filename)
      end

      source = image(layer.image)
      source.local? ? source.path : File.join(output_dir, source.filename)
    end

    def composition_names = composition_config.names

    def composition(name)
      composition_config.fetch(name)
    end

    def shot(name) = shot_config.fetch(name)

    def path_for(shot)
      shot.path_template.gsub(/%\{(\w+)\}/) do
        key = Regexp.last_match(1)
        raise Error, "#{shot.name}: no target named #{key.inspect} in #{@path}" unless targets.key?(key)

        value = targets[key]
        raise Error, "#{shot.name}: targets.#{key} is not set in #{@path}" if value.nil? || value.empty?

        value
      end
    end

    private

    def defaults
      @data.fetch("defaults", {})
    end

    def shot_config
      @shot_config ||= ShotConfig.new(shot_data, path: @path,
                                                 defaults: { viewport: viewport, scale: scale, format: format,
                                                             output_dir: output_dir })
    end

    def targets
      @targets ||= @data.fetch("targets", {}).transform_values { |value| value&.to_s }
    end

    def shot_data
      @data.fetch("shots")
    rescue KeyError
      raise Error, "shots is missing from #{@path}"
    end

    def image_config
      @image_config ||= ImageConfig.new(@data.fetch("images", {}), path: @path).tap do |config|
        reject_clashes(config.names)
      end
    end

    def reject_clashes(names)
      clashes = names & shot_data.keys
      return if clashes.empty?

      raise Error, "#{clashes.join(", ")} named as both a shot and an image in #{@path}"
    end

    def composition_config
      @composition_config ||= CompositionConfig.new(@data.fetch("compositions", {}), path: @path)
    end
  end
end
