require "test_helper"

class BookTest < ActiveSupport::TestCase
  test "is valid with a six-digit serial number, title and author" do
    assert Book.new(serial_number: "000123", title: "Dune", author: "Frank Herbert").valid?
  end

  test "requires a six-digit serial number" do
    %w[12345 1234567 12a456].each do |serial|
      book = Book.new(serial_number: serial, title: "Dune", author: "Frank Herbert")
      assert_not book.valid?, "#{serial} should be invalid"
      assert_includes book.errors[:serial_number], "must be a six-digit number"
    end
  end

  test "requires a unique serial number" do
    create_book(serial_number: "100500")
    book = Book.new(serial_number: "100500", title: "Other", author: "Someone")

    assert_not book.valid?
    assert_includes book.errors[:serial_number], "has already been taken"
  end

  test "allows several copies of the same title" do
    create_book(title: "Dune")
    assert create_book(title: "Dune").persisted?
  end

  test "strips surrounding whitespace" do
    book = create_book(serial_number: " 123456 ", title: "  Dune ", author: " Frank Herbert  ")

    assert_equal [ "123456", "Dune", "Frank Herbert" ], [ book.serial_number, book.title, book.author ]
  end

  test "requires title and author" do
    book = Book.new(serial_number: "123456")

    assert_not book.valid?
    assert_includes book.errors[:title], "can't be blank"
    assert_includes book.errors[:author], "can't be blank"
  end

  test "borrow! lends the book for 30 days" do
    book = create_book
    reader = create_reader

    freeze_time do
      borrowing = book.borrow!(reader)

      assert book.borrowed?
      assert_equal reader, borrowing.reader
      assert_equal Time.current, borrowing.borrowed_at
      assert_equal 30.days.from_now, borrowing.due_at
    end
  end

  test "borrow! fails when the book is already borrowed" do
    book = create_book
    book.borrow!(create_reader)

    error = assert_raises(ActiveRecord::RecordInvalid) { book.borrow!(create_reader) }
    assert_includes error.record.errors[:book], "is already borrowed"
  end

  test "the database allows only one active borrowing per book, even if validations are skipped" do
    book = create_book
    book.borrow!(create_reader)
    second = Borrowing.new(book: book, reader: create_reader, borrowed_at: Time.current, due_at: 30.days.from_now)

    assert_raises(ActiveRecord::RecordNotUnique) { second.save!(validate: false) }
  end

  test "return! closes the current borrowing" do
    book = create_book
    borrowing = book.borrow!(create_reader)

    book.return!

    assert_not book.borrowed?
    assert borrowing.reload.returned?
  end

  test "return! fails when the book is not borrowed" do
    book = create_book

    error = assert_raises(ActiveRecord::RecordInvalid) { book.return! }
    assert_includes error.record.errors[:base], "Book is not currently borrowed"
  end

  test "return! reports the error only once when called repeatedly on the same object" do
    book = create_book
    2.times { book.return! rescue nil }

    assert_equal [ "Book is not currently borrowed" ], book.errors.full_messages
  end

  test "a returned book can be borrowed again and keeps its history" do
    book = create_book
    book.borrow!(create_reader)
    book.return!
    second = book.borrow!(create_reader)

    assert book.borrowed?
    assert_equal 2, book.borrowings.count

    book.return!

    assert_not book.borrowed?
    assert second.reload.returned?
  end

  test "can't be deleted while borrowed" do
    book = create_book
    book.borrow!(create_reader)

    assert_not book.destroy
    assert_includes book.errors[:base], "Cannot delete a book that is currently borrowed"
    assert Book.exists?(book.id)
    assert_equal 1, Borrowing.count
  end

  test "deleting an available book removes its history" do
    book = create_book
    book.borrow!(create_reader)
    book.return!

    assert book.destroy
    assert_equal 0, Borrowing.count
  end
end
