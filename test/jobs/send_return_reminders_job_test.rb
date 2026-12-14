require "test_helper"

class SendReturnRemindersJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test "sends a reminder 3 days before the due date and on the due date" do
    due_in_three_days = borrow_due_on(Date.new(2026, 2, 4))
    due_today = borrow_due_on(Date.new(2026, 2, 1))
    borrow_due_on(Date.new(2026, 2, 3))
    borrow_due_on(Date.new(2026, 2, 5))

    SendReturnRemindersJob.perform_now(Date.new(2026, 2, 1))

    assert_enqueued_emails 2
    assert_enqueued_email_with ReturnReminderMailer, :due_soon, args: [ due_in_three_days ]
    assert_enqueued_email_with ReturnReminderMailer, :due_today, args: [ due_today ]
  end

  test "sends no reminders for returned books" do
    [ Date.new(2026, 2, 1), Date.new(2026, 2, 4) ].each do |due_date|
      borrow_due_on(due_date).update!(returned_at: Time.current)
    end

    SendReturnRemindersJob.perform_now(Date.new(2026, 2, 1))

    assert_no_enqueued_emails
  end

  private

  def borrow_due_on(date)
    travel_to(date.in_time_zone.change(hour: 15) - Borrowing::LOAN_PERIOD) do
      create_book.borrow!(create_reader)
    end
  end
end
