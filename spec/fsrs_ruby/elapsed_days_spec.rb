# frozen_string_literal: true

RSpec.describe 'Elapsed days between reviews' do
  let(:fsrs) { FsrsRuby.new }
  let(:last_review) { Time.utc(2024, 1, 1, 22) }
  let(:card) do
    FsrsRuby::Card.new(
      due: last_review, stability: 5.0, difficulty: 5.0,
      state: FsrsRuby::State::REVIEW, reps: 3, last_review: last_review
    )
  end

  def review_at(time)
    fsrs.next(card, time, FsrsRuby::Rating::GOOD)
  end

  it 'counts a review on the next UTC day as one day' do
    result = review_at(Time.utc(2024, 1, 2, 8))

    expect(result.log.elapsed_days).to eq(1)
    # Value from ts-fsrs 6.0.1
    expect(result.card.stability).to be_close_to_ts(8.26920361)
  end

  it 'counts a review on the same UTC day as zero days' do
    expect(review_at(Time.utc(2024, 1, 1, 23, 59, 59)).log.elapsed_days).to eq(0)
  end

  it 'does not depend on the time zone of the given times' do
    expect(review_at(Time.new(2024, 1, 2, 1, 0, 0, '+02:00')).log.elapsed_days).to eq(0)
    expect(review_at(Time.new(2024, 1, 1, 23, 0, 0, '-05:00')).log.elapsed_days).to eq(1)
  end

  it 'rejects a review on an earlier day' do
    expect { review_at(Time.utc(2023, 12, 31)) }.to raise_error(ArgumentError, /Invalid delta_t/)
  end
end
