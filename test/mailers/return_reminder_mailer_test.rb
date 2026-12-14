require "test_helper"

class ReturnReminderMailerTest < ActionMailer::TestCase
  setup do
    book = create_book(title: "Dune", author: "Frank Herbert", serial_number: "100001")
    reader = create_reader(name: "Ann Reader", email: "ann@example.com")
    travel_to(Time.zone.parse("2026-01-01 10:00")) { @borrowing = book.borrow!(reader) }
  end

  test "due_soon reminds the reader 3 days before the due date" do
    mail = ReturnReminderMailer.due_soon(@borrowing)

    assert_equal [ "ann@example.com" ], mail.to
    assert_equal [ "library@example.com" ], mail.from
    assert_equal "Reminder: \"Dune\" is due in 3 days", mail.subject
    assert_includes mail.body.to_s, "Hello Ann Reader"
    assert_includes mail.body.to_s, "due in 3 days, on January 31, 2026"
  end

  test "due_today reminds the reader on the due date" do
    mail = ReturnReminderMailer.due_today(@borrowing)

    assert_equal [ "ann@example.com" ], mail.to
    assert_equal "Reminder: \"Dune\" is due today", mail.subject
    assert_includes mail.body.to_s, "due today, January 31, 2026"
  end
end
