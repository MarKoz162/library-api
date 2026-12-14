class Book < ApplicationRecord
  SERIAL_NUMBER_FORMAT = /\A\d{6}\z/

  before_destroy :prevent_destroy_while_borrowed

  has_many :borrowings, dependent: :destroy
  has_one :current_borrowing, -> { active }, class_name: "Borrowing"

  normalizes :serial_number, :title, :author, with: ->(value) { value.strip }

  validates :serial_number, presence: true, uniqueness: true,
                            format: { with: SERIAL_NUMBER_FORMAT, message: "must be a six-digit number" }
  validates :title, :author, presence: true

  def borrowed?
    current_borrowing.present?
  end

  def borrow!(reader)
    with_lock do
      borrowings.create!(reader: reader)
    end
  end

  def return!
    with_lock do
      borrowing = borrowings.active.first
      if borrowing.nil?
        errors.clear
        errors.add(:base, "Book is not currently borrowed")
        raise ActiveRecord::RecordInvalid, self
      end

      borrowing.update!(returned_at: Time.current)
      borrowing
    end
  end

  def destroy
    with_lock { super }
  end

  private

  def prevent_destroy_while_borrowed
    return unless borrowed?

    errors.clear
    errors.add(:base, "Cannot delete a book that is currently borrowed")
    throw :abort
  end
end
