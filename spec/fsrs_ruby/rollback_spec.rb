# frozen_string_literal: true

RSpec.describe 'FSRSInstance#rollback' do
  let(:fsrs) { FsrsRuby.new }
  let(:now) { Time.utc(2024, 1, 1, 12) }
  let(:new_card) { FsrsRuby.create_empty_card(now) }
  let(:review_card) { fsrs.next(new_card, now, FsrsRuby::Rating::EASY).card }

  ratings = [FsrsRuby::Rating::AGAIN, FsrsRuby::Rating::HARD, FsrsRuby::Rating::GOOD, FsrsRuby::Rating::EASY]

  [true, false].each do |short_term|
    ratings.each do |rating|
      it "restores every field (short_term: #{short_term}, rating: #{rating})" do
        fsrs = FsrsRuby.new(enable_short_term: short_term)
        card = new_card

        # Walks through new, learning, review and relearning cards
        [3, 3, 3, 1, 1, 3].each do |step|
          result = fsrs.next(card, card.due, rating)
          expect(fsrs.rollback(result.card, result.log).to_h).to eq(card.to_h)

          card = fsrs.next(card, card.due, step).card
        end
      end
    end
  end

  it 'schedules the same way after undoing a mistaken rating' do
    mistake = fsrs.next(review_card, review_card.due, FsrsRuby::Rating::AGAIN)
    restored = fsrs.rollback(mistake.card, mistake.log)

    expected = fsrs.next(review_card, review_card.due, FsrsRuby::Rating::GOOD).card
    actual = fsrs.next(restored, review_card.due, FsrsRuby::Rating::GOOD).card

    expect(actual.to_h).to eq(expected.to_h)
  end

  it 'derives last_review for logs that do not have it' do
    result = fsrs.next(review_card, review_card.due, FsrsRuby::Rating::GOOD)
    result.log.last_review = nil

    expect(fsrs.rollback(result.card, result.log).last_review).to eq(review_card.last_review)
  end
end
