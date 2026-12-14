require "test_helper"

class SendReturnRemindersJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  TODAY = Date.new(2026, 2, 1)

  test "sends a reminder 3 days before the due date and on the due date" do
    due_in_three_days = borrow_due_on(TODAY + 3)
    due_today = borrow_due_on(TODAY)
    borrow_due_on(TODAY + 4)

    SendReturnRemindersJob.perform_now(TODAY)

    assert_enqueued_emails 2
    assert_enqueued_email_with ReturnReminderMailer, :due_soon, args: [ due_in_three_days ]
    assert_enqueued_email_with ReturnReminderMailer, :due_today, args: [ due_today ]
  end

  test "sends each reminder only once" do
    borrowing = borrow_due_on(TODAY + 3)

    2.times { SendReturnRemindersJob.perform_now(TODAY) }
    SendReturnRemindersJob.perform_now(TODAY + 1)
    assert_enqueued_emails 1

    SendReturnRemindersJob.perform_now(TODAY + 3)
    assert_enqueued_emails 2
    assert_enqueued_email_with ReturnReminderMailer, :due_today, args: [ borrowing ]
  end

  test "catches up a due-soon reminder missed while the app was down" do
    borrowing = borrow_due_on(TODAY + 2)

    SendReturnRemindersJob.perform_now(TODAY)

    assert_enqueued_email_with ReturnReminderMailer, :due_soon, args: [ borrowing ]
  end

  test "skips a due-today reminder once the due date has passed" do
    borrow_due_on(TODAY - 1)

    SendReturnRemindersJob.perform_now(TODAY)

    assert_no_enqueued_emails
  end

  test "does not send a reminder that a run at the same moment has already claimed" do
    borrow_due_on(TODAY)
    other_run = ->(borrowing) { Borrowing.where(id: borrowing.id).update_all(due_today_reminded_at: Time.current) }
    Borrowing.set_callback(:find, :after, other_run)

    SendReturnRemindersJob.perform_now(TODAY)

    assert_no_enqueued_emails
  ensure
    Borrowing.skip_callback(:find, :after, other_run)
  end

  test "retries a reminder on the next run if queuing its email failed" do
    borrowing = borrow_due_on(TODAY)

    with_mail_queue_down do
      assert_raises(RuntimeError) { SendReturnRemindersJob.perform_now(TODAY) }
    end
    SendReturnRemindersJob.perform_now(TODAY)

    assert_enqueued_email_with ReturnReminderMailer, :due_today, args: [ borrowing ]
  end

  test "sends no reminders for returned books" do
    [ TODAY, TODAY + 3 ].each do |due_date|
      borrow_due_on(due_date).update!(returned_at: Time.current)
    end

    SendReturnRemindersJob.perform_now(TODAY)

    assert_no_enqueued_emails
  end

  private

  def with_mail_queue_down
    queue_down = ->(_job) { raise "mail queue is down" }
    ActionMailer::MailDeliveryJob.set_callback(:enqueue, :before, queue_down)
    yield
  ensure
    ActionMailer::MailDeliveryJob.skip_callback(:enqueue, :before, queue_down)
  end

  def borrow_due_on(date)
    travel_to(date.in_time_zone.change(hour: 15) - Borrowing::LOAN_PERIOD) do
      create_book.borrow!(create_reader)
    end
  end
end
