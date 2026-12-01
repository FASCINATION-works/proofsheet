# frozen_string_literal: true

RSpec.describe Proofsheet::Keys do
  it "turns a combination into modifiers held with a key" do
    expect(described_class.parse("cmd+k")).to eq([:meta, "k"])
    expect(described_class.parse("ctrl+shift+P")).to eq([:control, :shift, "P"])
  end

  it "names special keys" do
    expect(described_class.parse("Enter")).to eq([:enter])
    expect(described_class.parse("esc")).to eq([:escape])
    expect(described_class.parse("down")).to eq([:arrow_down])
  end
end
