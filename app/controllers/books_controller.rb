class BooksController < ApplicationController
  before_action :set_book, only: %i[show destroy borrow return_book]

  def index
    @books = Book.includes(current_borrowing: :reader).order(:title, :serial_number)
  end

  def show
    @borrowings = @book.borrowings.includes(:reader).order(borrowed_at: :desc)
  end

  def create
    @book = Book.create!(book_params)
    render_book status: :created
  end

  def destroy
    if @book.destroy
      head :no_content
    else
      render_errors @book.errors.full_messages, status: :unprocessable_entity
    end
  end

  def borrow
    reader = Reader.find_by!(card_number: params.expect(:card_number))
    @book.borrow!(reader)
    render_book
  end

  def return_book
    @book.return!
    render_book
  end

  private

  def set_book
    @book = Book.find(params[:id])
  end

  def book_params
    params.expect(book: %i[serial_number title author])
  end

  def render_book(status: :ok)
    render partial: "books/book", locals: { book: @book }, status: status
  end
end
