ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    def create_book(**attrs)
      Book.create!({ serial_number: next_number, title: "Dune", author: "Frank Herbert" }.merge(attrs))
    end

    def create_reader(**attrs)
      number = next_number
      Reader.create!({ card_number: number, name: "Ann Reader", email: "reader#{number}@example.com" }.merge(attrs))
    end

    private

    def next_number
      @number_sequence = (@number_sequence || 100_000) + 1
      @number_sequence.to_s
    end
  end
end
