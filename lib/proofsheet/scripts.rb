# frozen_string_literal: true

module Proofsheet
  # JavaScript the browser evaluates while waiting for pages and measuring elements.
  module Scripts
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
  end
end
