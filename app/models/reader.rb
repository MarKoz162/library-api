class Reader < ApplicationRecord
  CARD_NUMBER_FORMAT = /\A\d{6}\z/

  has_many :borrowings, dependent: :restrict_with_error

  normalizes :card_number, :name, with: ->(value) { value.strip }
  normalizes :email, with: ->(value) { value.strip.downcase }

  validates :card_number, presence: true, uniqueness: true,
                          format: { with: CARD_NUMBER_FORMAT, message: "must be a six-digit number" }
  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
