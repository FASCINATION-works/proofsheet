# frozen_string_literal: true

require_relative "proofsheet/version"

module Proofsheet
  class Error < StandardError
  end
end

require_relative "proofsheet/keys"
require_relative "proofsheet/scripts"
require_relative "proofsheet/browser"
require_relative "proofsheet/clip"
require_relative "proofsheet/credentials"
require_relative "proofsheet/download"
require_relative "proofsheet/composition_config"
require_relative "proofsheet/image_config"
require_relative "proofsheet/shot_config"
require_relative "proofsheet/manifest"
require_relative "proofsheet/shot_image"
require_relative "proofsheet/capturer"
require_relative "proofsheet/cropper"
require_relative "proofsheet/rounded_corners"
require_relative "proofsheet/composer"
require_relative "proofsheet/cli"
