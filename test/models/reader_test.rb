require "test_helper"

class ReaderTest < ActiveSupport::TestCase
  test "is valid with a six-digit card number, name and email" do
    assert Reader.new(card_number: "000042", name: "Ann", email: "ann@example.com").valid?
  end

  test "requires a six-digit card number" do
    %w[12345 1234567 12a456].each do |card|
      reader = Reader.new(card_number: card, name: "Ann", email: "ann@example.com")
      assert_not reader.valid?, "#{card} should be invalid"
      assert_includes reader.errors[:card_number], "must be a six-digit number"
    end
  end

  test "requires a name" do
    reader = Reader.new(card_number: "123456", name: " ", email: "ann@example.com")

    assert_not reader.valid?
    assert_includes reader.errors[:name], "can't be blank"
  end

  test "requires a unique card number" do
    create_reader(card_number: "200200")
    reader = Reader.new(card_number: "200200", name: "Bob", email: "bob@example.com")

    assert_not reader.valid?
    assert_includes reader.errors[:card_number], "has already been taken"
  end

  test "requires a valid email" do
    reader = Reader.new(card_number: "123456", name: "Ann", email: "not-an-email")

    assert_not reader.valid?
    assert_includes reader.errors[:email], "is invalid"
  end

  test "treats emails as unique regardless of case and spacing" do
    create_reader(email: "ann@example.com")
    reader = Reader.new(card_number: "123456", name: "Ann", email: "  ANN@Example.com ")

    assert_equal "ann@example.com", reader.email
    assert_not reader.valid?
    assert_includes reader.errors[:email], "has already been taken"
  end

  test "can't be deleted once they have borrowed a book" do
    reader = create_reader
    create_book.borrow!(reader)

    assert_not reader.destroy
    assert Reader.exists?(reader.id)
  end
end
