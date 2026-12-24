require 'rails_helper'

RSpec.describe AI::CodeReview::DiffAssembler do
  it 'joins file diffs' do
    text = described_class.new(files: [{ path: 'a.rb', diff: '+1' }, { path: 'b.rb', diff: '+2' }]).perform
    expect(text).to eq("a.rb\n+1\nb.rb\n+2\n")
  end

  it 'omits files over the limit and says so' do
    files = [{ path: 'a.rb', diff: 'x' * 10 }, { path: 'big.rb', diff: 'y' * 100 }]
    text = described_class.new(files:, max_chars: 30).perform
    expect(text).to include('a.rb')
    expect(text).not_to include('yyy')
    expect(text).to include('1 file(s) omitted', 'big.rb')
  end

  it 'notes files without diff body' do
    text = described_class.new(files: [{ path: 'x.bin', diff: '', note: 'binary' }]).perform
    expect(text).to include('[diff not included: binary]')
  end
end
