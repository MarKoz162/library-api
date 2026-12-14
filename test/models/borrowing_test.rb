require "test_helper"

class BorrowingTest < ActiveSupport::TestCase
  test "due date defaults to 30 days after the borrow date" do
    borrowed_at = Time.zone.parse("2026-01-01 10:00")
    borrowing = Borrowing.create!(book: create_book, reader: create_reader, borrowed_at: borrowed_at)

    assert_equal Time.zone.parse("2026-01-31 10:00"), borrowing.due_at
  end

  test "is not overdue during the whole due date, even after the borrow time" do
    borrowing = borrow_at("2026-01-01 15:00")

    assert_not borrowing.overdue?(Date.new(2026, 1, 30))
    travel_to(Time.zone.parse("2026-01-31 23:59")) { assert_not borrowing.overdue? }
  end

  test "is overdue from the day after the due date while not returned" do
    borrowing = borrow_at("2026-01-01 15:00")

    assert borrowing.overdue?(Date.new(2026, 2, 1))

    borrowing.update!(returned_at: Time.current)
    assert_not borrowing.overdue?(Date.new(2026, 2, 1))
  end

  test "an already returned loan can be recorded while the book is out" do
    book = create_book
    book.borrow!(create_reader)

    history = book.borrowings.create!(reader: create_reader, borrowed_at: 60.days.ago, returned_at: 45.days.ago)

    assert history.persisted?
  end

  test "active scope returns only borrowings that are not returned" do
    returned = create_book.borrow!(create_reader)
    returned.update!(returned_at: Time.current)
    active = create_book.borrow!(create_reader)

    assert_equal [ active ], Borrowing.active.to_a
  end

  private

  def borrow_at(time)
    travel_to(Time.zone.parse(time)) { create_book.borrow!(create_reader) }
  end
end
