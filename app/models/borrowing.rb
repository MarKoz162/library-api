class Borrowing < ApplicationRecord
  LOAN_PERIOD = 30.days
  REMINDER_DAYS_BEFORE_DUE = 3

  belongs_to :book
  belongs_to :reader

  scope :active, -> { where(returned_at: nil) }
  scope :due_between, ->(first_day, last_day) { where(due_at: first_day.beginning_of_day..last_day.end_of_day) }

  before_validation :set_loan_dates, on: :create

  validates :borrowed_at, :due_at, presence: true
  validate :book_must_be_available, on: :create

  def returned?
    returned_at.present?
  end

  def overdue?(today = Date.current)
    !returned? && due_at.to_date < today
  end

  private

  def set_loan_dates
    self.borrowed_at ||= Time.current
    self.due_at ||= borrowed_at + LOAN_PERIOD
  end

  def book_must_be_available
    return if returned? || book.nil?

    errors.add(:book, "is already borrowed") if Borrowing.active.exists?(book_id: book.id)
  end
end
