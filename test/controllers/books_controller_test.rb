require "test_helper"

class BooksControllerTest < ActionDispatch::IntegrationTest
  test "GET /books lists books sorted by title with their availability" do
    available = create_book(title: "Hobbit")
    borrowed = create_book(title: "Dune")
    reader = create_reader(name: "Ann Reader")
    borrowed.borrow!(reader)

    get books_path, as: :json

    assert_response :ok
    assert_equal [ borrowed.id, available.id ], json.map { it["id"] }

    dune, hobbit = json
    assert_equal "borrowed", dune["status"]
    assert_equal "Ann Reader", dune.dig("current_borrowing", "reader", "name")
    assert_equal "available", hobbit["status"]
    assert_nil hobbit["current_borrowing"]
  end

  test "GET /books loads loans and readers in 3 queries, not one per book" do
    3.times { create_book.borrow!(create_reader) }

    assert_queries_count(3) { get books_path, as: :json }
  end

  test "GET /books marks a loan past its due date as overdue" do
    book = create_book
    travel_to(31.days.ago) { book.borrow!(create_reader) }

    get books_path, as: :json

    assert_equal true, json.first.dig("current_borrowing", "overdue")
  end

  test "GET /books/:id shows the book with its full borrowing history, newest first" do
    book = create_book
    first_reader = create_reader(name: "First")
    second_reader = create_reader(name: "Second")
    travel_to(2.months.ago) { book.borrow!(first_reader) }
    travel_to(1.month.ago) { book.return! }
    book.borrow!(second_reader)

    get book_path(book), as: :json

    assert_response :ok
    assert_equal book.serial_number, json["serial_number"]
    assert_equal "borrowed", json["status"]
    assert_equal %w[Second First], json["borrowings"].map { it.dig("reader", "name") }

    latest, oldest = json["borrowings"]
    assert_nil latest["returned_at"]
    assert_not_nil oldest["returned_at"]
    assert_equal second_reader.email, latest.dig("reader", "email")
  end

  test "GET /books/:id returns 404 for an unknown book" do
    get book_path(id: 0), as: :json

    assert_response :not_found
    assert_equal [ "Book not found" ], json["errors"]
  end

  test "POST /books creates a book" do
    assert_difference -> { Book.count }, 1 do
      post books_path, params: { serial_number: "123456", title: "Dune", author: "Frank Herbert" }, as: :json
    end

    assert_response :created
    assert_equal "123456", json["serial_number"]
    assert_equal "available", json["status"]
  end

  test "POST /books returns validation errors" do
    post books_path, params: { serial_number: "12", title: "", author: "Frank Herbert" }, as: :json

    assert_response :unprocessable_entity
    assert_includes json["errors"], "Serial number must be a six-digit number"
    assert_includes json["errors"], "Title can't be blank"
  end

  test "POST /books returns 422 when a simultaneous request saves the same serial number first" do
    other_request = ->(_book) { Book.insert!({ serial_number: "123456", title: "Other", author: "Someone" }) }
    Book.set_callback(:validation, :after, other_request)

    post books_path, params: { serial_number: "123456", title: "Dune", author: "Frank Herbert" }, as: :json

    assert_response :unprocessable_entity
    assert_equal [ "Record already exists" ], json["errors"]
  ensure
    Book.skip_callback(:validation, :after, other_request)
  end

  test "POST /books returns 400 in the usual error format for malformed JSON" do
    post books_path, params: +"{bad json", headers: { "CONTENT_TYPE" => "application/json" }

    assert_response :bad_request
    assert_equal [ "Request body is not valid JSON" ], json["errors"]
  end

  test "POST /books returns 400 when the book params are missing" do
    post books_path, params: {}, as: :json

    assert_response :bad_request
  end

  test "DELETE /books/:id deletes an available book" do
    book = create_book

    delete book_path(book), as: :json

    assert_response :no_content
    assert_not Book.exists?(book.id)
  end

  test "DELETE /books/:id refuses to delete a borrowed book" do
    book = create_book
    book.borrow!(create_reader)

    delete book_path(book), as: :json

    assert_response :unprocessable_entity
    assert_equal [ "Cannot delete a book that is currently borrowed" ], json["errors"]
    assert Book.exists?(book.id)
  end

  test "POST /books/:id/borrow lends the book to the reader with the given card number for 30 days" do
    book = create_book
    reader = create_reader(card_number: "424242")

    freeze_time do
      post borrow_book_path(book), params: { card_number: "424242" }, as: :json

      assert_response :ok
      assert_equal "borrowed", json["status"]
      assert_equal reader.id, json.dig("current_borrowing", "reader", "id")
      assert_equal Time.current.as_json, json.dig("current_borrowing", "borrowed_at")
      assert_equal 30.days.from_now.as_json, json.dig("current_borrowing", "due_at")
      assert_equal false, json.dig("current_borrowing", "overdue")
    end
  end

  test "POST /books/:id/borrow refuses a book that is already borrowed" do
    book = create_book
    book.borrow!(create_reader)
    other = create_reader

    post borrow_book_path(book), params: { card_number: other.card_number }, as: :json

    assert_response :unprocessable_entity
    assert_equal [ "Book is already borrowed" ], json["errors"]
  end

  test "POST /books/:id/borrow returns 404 for an unknown card number" do
    post borrow_book_path(create_book), params: { card_number: "999999" }, as: :json

    assert_response :not_found
    assert_equal [ "Reader not found" ], json["errors"]
  end

  test "POST /books/:id/borrow returns 400 without a card number" do
    post borrow_book_path(create_book), params: {}, as: :json

    assert_response :bad_request
  end

  test "POST /books/:id/return returns the book" do
    book = create_book
    book.borrow!(create_reader)

    post return_book_path(book), as: :json

    assert_response :ok
    assert_equal "available", json["status"]
    assert_not_nil book.borrowings.last.returned_at
  end

  test "POST /books/:id/return refuses a book that is not borrowed" do
    post return_book_path(create_book), as: :json

    assert_response :unprocessable_entity
    assert_equal [ "Book is not currently borrowed" ], json["errors"]
  end

  private

  def json
    response.parsed_body
  end
end
