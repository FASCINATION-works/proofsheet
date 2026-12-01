# frozen_string_literal: true

require "capybara"

RSpec.describe Proofsheet::Browser do
  subject(:browser) do
    described_class.allocate.tap { |instance| instance.instance_variable_set(:@session, session) }
  end

  let(:session) { instance_double(Capybara::Session) }
  let(:node) { instance_double(Capybara::Node::Element) }

  before do
    allow(session).to receive(:find).with(".hero", match: :first).and_return(node)
  end

  it "returns the browser-selected source of an image" do
    allow(node).to receive(:tag_name).and_return("img")
    allow(session).to receive(:evaluate_script)
      .with("arguments[0].currentSrc || arguments[0].src", node)
      .and_return("https://cdn.example.test/hero@2x.webp")

    expect(browser.image_url_for(".hero")).to eq("https://cdn.example.test/hero@2x.webp")
  end

  it "refuses a selector that does not select an image" do
    allow(node).to receive(:tag_name).and_return("div")

    expect { browser.image_url_for(".hero") }
      .to raise_error(Proofsheet::Error, /selected <div>, expected <img>/)
  end

  it "clicks the button inside a banner that is showing" do
    allow(session).to receive(:evaluate_script).with(described_class::LOADED).and_return(true)
    allow(session).to receive(:has_css?).with(".banner", wait: 0).and_return(true)
    allow(session).to receive(:within).with(".banner").and_yield
    allow(session).to receive(:click_button)
    allow(session).to receive(:assert_no_selector)

    browser.dismiss(".banner", "No thanks")

    expect(session).to have_received(:click_button).with("No thanks")
    expect(session).to have_received(:assert_no_selector).with(".banner")
  end

  it "does nothing when the banner is not showing" do
    allow(session).to receive(:evaluate_script).with(described_class::LOADED).and_return(true)
    allow(session).to receive(:has_css?).with(".banner", wait: 0).and_return(false)

    expect { browser.dismiss(".banner", "No thanks") }.not_to raise_error
  end

  it "scrolls instantly, so a page with smooth scrolling is not captured mid-scroll" do
    allow(session).to receive(:find).with("#pricing").and_return(node)
    allow(node).to receive(:execute_script)
    allow(session).to receive(:execute_script)
    allow(browser).to receive(:sleep)

    browser.scroll(to: "#pricing", by: -100)

    expect(node).to have_received(:execute_script).with("this.scrollIntoView({block: 'start', behavior: 'instant'})")
    expect(session).to have_received(:execute_script)
      .with("window.scrollBy({top: arguments[0], behavior: 'instant'})", -100)
  end

  it "presses a key combination on the focused element" do
    allow(session).to receive(:send_keys)
    allow(browser).to receive(:sleep)

    browser.press("cmd+k")

    expect(session).to have_received(:send_keys).with([:meta, "k"])
  end

  it "focuses an element" do
    allow(session).to receive(:find).with("#q").and_return(node)
    allow(node).to receive(:execute_script)
    allow(browser).to receive(:sleep)

    browser.focus("#q")

    expect(node).to have_received(:execute_script).with("this.focus()")
  end

  it "types into a field" do
    allow(session).to receive(:find).with("#q").and_return(node)
    allow(node).to receive(:send_keys)
    allow(browser).to receive(:sleep)

    browser.type("Button", into: "#q")

    expect(node).to have_received(:send_keys).with("Button")
  end

  it "refuses an image without a source" do
    allow(node).to receive(:tag_name).and_return("img")
    allow(session).to receive(:evaluate_script).and_return("")

    expect { browser.image_url_for(".hero") }
      .to raise_error(Proofsheet::Error, /image without a source/)
  end
end
