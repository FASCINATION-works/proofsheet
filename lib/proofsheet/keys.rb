# frozen_string_literal: true

module Proofsheet
  # Turns a key combination such as "cmd+k" or "enter" into the keys Capybara sends together.
  module Keys
    ALIASES = {
      "cmd" => :meta, "command" => :meta, "ctrl" => :control, "option" => :alt,
      "esc" => :escape, "return" => :enter,
      "up" => :arrow_up, "down" => :arrow_down, "left" => :arrow_left, "right" => :arrow_right
    }.freeze

    def self.parse(combo)
      combo.split("+").map do |key|
        next key if key.length == 1

        name = key.downcase
        ALIASES.fetch(name) { name.to_sym }
      end
    end
  end
end
