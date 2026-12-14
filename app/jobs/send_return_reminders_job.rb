class SendReturnRemindersJob < ApplicationJob
  queue_as :default

  def perform(date = Date.current)
    Borrowing.active.due_on(date + Borrowing::REMINDER_DAYS_BEFORE_DUE.days).find_each do |borrowing|
      ReturnReminderMailer.due_soon(borrowing).deliver_later
    end

    Borrowing.active.due_on(date).find_each do |borrowing|
      ReturnReminderMailer.due_today(borrowing).deliver_later
    end
  end
end
