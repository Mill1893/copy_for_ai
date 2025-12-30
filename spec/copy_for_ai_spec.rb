# frozen_string_literal: true

RSpec.describe CopyForAi do
  it "has a version number" do
    expect(CopyForAi::VERSION).not_to be_nil
  end

  it "has a version that follows semantic versioning" do
    expect(CopyForAi::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
