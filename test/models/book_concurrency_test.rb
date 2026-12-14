require "test_helper"

class BookConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  # Widens the gap between reading the current state and saving, to force the race.
  PAUSE_AFTER_VALIDATION = ->(_borrowing) { sleep 0.2 }

  setup { Borrowing.set_callback(:validation, :after, PAUSE_AFTER_VALIDATION) }

  teardown do
    Borrowing.skip_callback(:validation, :after, PAUSE_AFTER_VALIDATION)
    Borrowing.delete_all
    Book.delete_all
    Reader.delete_all
  end

  test "two simultaneous borrows of the same copy: one succeeds, the other is rejected" do
    book = create_book
    readers = [ create_reader, create_reader ]

    results = run_twice_at_once { |i| Book.find(book.id).borrow!(readers[i]) }

    assert_equal %i[ok rejected], results.sort
    assert_equal 1, Borrowing.active.where(book: book).count
  end

  test "two simultaneous returns of the same copy: one succeeds, the other is rejected" do
    book = create_book
    book.borrow!(create_reader)

    results = run_twice_at_once { Book.find(book.id).return! }

    assert_equal %i[ok rejected], results.sort
  end

  test "deleting a copy while it is being borrowed: the borrow waits and then finds the book gone" do
    book = create_book
    reader = create_reader
    pause_inside_destroy = ->(_book) { sleep 0.3 }
    Book.set_callback(:destroy, :before, pause_inside_destroy)

    deleting = in_thread { Book.find(book.id).destroy ? :deleted : :refused }
    sleep 0.1
    borrowing = in_thread { Book.find(book.id).borrow!(reader) && :borrowed }

    assert_equal :deleted, deleting.value
    assert_equal :not_found, borrowing.value
    assert_not Book.exists?(book.id)
    assert_equal 0, Borrowing.count
  ensure
    Book.skip_callback(:destroy, :before, pause_inside_destroy)
  end

  private

  def in_thread(&action)
    Thread.new do
      ActiveRecord::Base.connection_pool.with_connection(&action)
    rescue ActiveRecord::RecordNotFound
      :not_found
    end
  end

  def run_twice_at_once(&action)
    start = Queue.new
    threads = 2.times.map do |i|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          start.pop
          action.call(i)
          :ok
        rescue ActiveRecord::RecordInvalid
          :rejected
        end
      end
    end
    2.times { start << :go }
    threads.map(&:value)
  end
end
